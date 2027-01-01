#!/usr/bin/env python3
"""Live proof of `kardio dev`, `kardio db seed` and `kardio console` on a real app,
with real signals and a real pseudo-terminal (Phase 3.3, criteria 1 to 9 and 12 to 14).

  python3 -I scripts/dev-loop-proof.py KARDIO_BIN APP_DIR PG_APP_DIR [SCENARIO...]

APP_DIR is a SQLite app and PG_APP_DIR a PostgreSQL app, both with the models of
tests/fixtures/live_app; scripts/dev-live-lane.sh makes them. Each scenario works on a copy. The terminal scenarios need the `pyte` package: it
renders what the author sees. The `pg` scenarios need Docker; they remove the
containers and volumes that they made, and no others. ENGINE names another engine.
Exit 0: every scenario passed.
"""
import fcntl, json, os, pty, re, select, shutil, signal, socket, struct, subprocess, sys
import tempfile, termios, threading, time, urllib.request
from concurrent.futures import ThreadPoolExecutor

KARDIO, APP, PG_APP = (os.path.abspath(a) for a in sys.argv[1:4])
ENGINE = os.environ.get("ENGINE", "docker")
START = 300  # a cold build on a small machine takes minutes
HANDLER = "app/actions/health.blood"


class Failed(Exception):
    pass


def need(ok, what, run=None):
    if not ok:
        raise Failed(what + ("\n" + run.text()[-3000:] if run else ""))


def free_port():
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


class Run:
    """One `kardio dev` on its own copy of the app and its own port."""

    def __init__(self, name, tui=False, edit=None, port=None, pg=False, env=None, start=True):
        self.dir, self.env = os.path.join(WORK, name), dict(os.environ, **(env or {}))
        shutil.copytree(PG_APP if pg else APP, self.dir, symlinks=True)
        shutil.rmtree(os.path.join(self.dir, ".kardio/dev"), ignore_errors=True)
        self.source = self.read(HANDLER)
        if edit:
            self.save(edit(self.source))
        # A PostgreSQL app gets no flag: Kardio itself finds the free ports.
        self.port, self.tui, self.pg = None if pg else port or free_port(), tui, pg
        if start:
            self.start()

    def start(self):
        self.raw, self.leave = b"", False
        args = [KARDIO, "dev"] + (["--port", str(self.port)] if self.port else [])
        if not self.tui:
            self.p = subprocess.Popen(args, cwd=self.dir, env=self.env, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, start_new_session=True)
            threading.Thread(target=self._read_pipe, args=(self.p.stdout,), daemon=True).start()
            return
        import pyte

        class Screen(pyte.Screen):
            # Two sequences that real terminals have and pyte lacks.
            def scroll_up(self, n=1, **_):
                top, bottom = self.margins or (0, self.lines - 1)
                y, self.cursor.y = self.cursor.y, top
                self.delete_lines(n or 1)
                self.cursor.y = y

            def repeat(self, n=1, **_):
                self.draw(self.last * (n or 1))

            def draw(self, data):
                super().draw(data)
                self.last = data[-1:]

        class Stream(pyte.ByteStream):
            csi = dict(pyte.ByteStream.csi, S="scroll_up", b="repeat")
            events = pyte.ByteStream.events | {"scroll_up", "repeat"}

        self.master, slave = pty.openpty()
        self.slave = slave
        fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack("HHHH", 30, 100, 0, 0))
        self.before = termios.tcgetattr(slave)
        self.screen = Screen(100, 30)
        self.stream = Stream(self.screen)
        self.p = subprocess.Popen(args + ["--tui"], cwd=self.dir, stdin=slave, stdout=slave, stderr=slave, env=dict(os.environ, TERM="xterm-256color"),
                                  preexec_fn=lambda: (os.setsid(), fcntl.ioctl(0, termios.TIOCSCTTY, 0)))
        threading.Thread(target=self._read_pty, daemon=True).start()

    def _read_pipe(self, pipe):
        # Only this thread closes the pipe: a close() elsewhere waits for a read that is in progress.
        while not self.leave:
            if select.select([pipe], [], [], 0.1)[0]:
                data = os.read(pipe.fileno(), 65536)
                if not data:
                    break
                self.raw += data
        pipe.close()

    def _read_pty(self):
        while True:
            try:
                data = os.read(self.master, 65536)
            except OSError:
                return
            self.raw += data
            self.stream.feed(data)

    def text(self):
        if self.tui:
            return "\n".join(line.rstrip() for line in self.screen.display)
        return self.raw.decode("utf-8", "replace")

    def read(self, path):
        with open(os.path.join(self.dir, path)) as f:
            return f.read()

    def save(self, text, path=HANDLER):
        with open(os.path.join(self.dir, path), "w") as f:
            f.write(text)

    def status(self, value):
        """The handler that answers `value`; `None` makes a red check."""
        return self.source.replace('status: "ok"', 'status: "%s"' % value if value else "status: nope")

    def state(self, name):
        """A value that `kardio dev` keeps for the next start."""
        try:
            return dict(line.split("=", 1) for line in self.read(".kardio/dev/state").splitlines() if "=" in line).get(name)
        except OSError:
            return None

    def kardio(self, *args):
        done = subprocess.run([KARDIO, *args], cwd=self.dir, env=self.env, capture_output=True, text=True, stdin=subprocess.DEVNULL)
        need(done.returncode == 0, "kardio %s: exit %d\n%s" % (" ".join(args), done.returncode, done.stdout + done.stderr))
        return done.stdout

    def owned(self, kind):
        """The containers or volumes of this app."""
        args = {"container": ["ps", "-a"], "volume": ["volume", "ls"]}[kind]
        return subprocess.run([ENGINE, *args, "-q", "--filter", "label=com.docker.compose.project=" + self.state("project")], capture_output=True, text=True).stdout.split()

    def answer(self):
        try:
            return urllib.request.urlopen("http://127.0.0.1:%d/health" % (self.port or int(self.state("app_port") or 1)), timeout=2).read().decode()
        except OSError:
            return ""

    def wait(self, what, ready, seconds=60):
        end = time.time() + seconds
        while time.time() < end:
            if ready():
                return
            need(self.p.poll() is None, "kardio dev ended while waiting for: " + what, self)
            time.sleep(0.1)
        raise Failed("no %s within %d s\n%s" % (what, seconds, self.text()[-3000:]))

    def ready(self, value="ok"):
        self.wait("answer " + value, lambda: '"%s"' % value in self.answer(), START)

    def app_pids(self):
        out = []
        for pid in filter(str.isdigit, os.listdir("/proc")):
            try:
                if os.path.realpath("/proc/%s/cwd" % pid) == os.path.realpath(self.dir) and ".kardio/dev/app" in open("/proc/%s/cmdline" % pid).read():
                    out.append(int(pid))
            except OSError:
                pass
        return out

    def ended(self):
        try:
            self.p.wait(30)
        except subprocess.TimeoutExpired:
            self.p.kill()
            raise Failed("kardio dev did not end\n" + self.text()[-3000:])
        time.sleep(0.3)
        left = self.app_pids()
        for pid in left:
            os.kill(pid, signal.SIGKILL)
        need(not left, "the app outlived kardio dev")
        need(self.p.returncode == 0, "exit %s, want 0" % self.p.returncode, self)


def save_loop():
    """Green save, red save with its error, and the old app goes on."""
    run = Run("save")
    run.ready()
    run.wait("ready line", lambda: "server: ready http://127.0.0.1:%d" % run.port in run.text())
    need("restarting" not in run.text(), "restarting without a restart", run)
    need(not os.path.exists(os.path.join(run.dir, ".kardio/dev/compose.yaml")), "a SQLite app does not need a container engine")
    run.save(run.status("new"))
    run.ready("new")
    run.wait("one restarting line", lambda: run.text().count("server: restarting") == 1)
    run.save(run.status(None))
    run.wait("the error of the red check", lambda: "nope is not bound" in run.text())
    need('"new"' in run.answer(), "the old app stopped after a red save", run)
    need(run.text().count("server: restarting") == 1, "restarting after a red save", run)
    run.wait("request in the log", lambda: "app: GET /health 200" in run.text())
    logs = subprocess.run([KARDIO, "dev", "logs"], cwd=run.dir, capture_output=True, text=True).stdout
    need("name=request_end" in logs, "kardio dev logs does not show the log of the app: " + logs[:400])
    os.killpg(run.p.pid, signal.SIGINT)
    run.ended()


def broken_start():
    """An app that does not compile waits for the save that repairs it."""
    run = Run("broken", edit=lambda text: text.replace('status: "ok"', "status: nope"))
    run.wait("one error and the wait", lambda: "log: waiting for the next save" in run.text(), START)
    need(run.text().count("kardio dev: ") == 1, "more than one error line", run)
    run.save(run.source.replace("status: nope", 'status: "ok"'))
    run.ready()
    run.p.send_signal(signal.SIGTERM)
    run.ended()


def failed_build():
    """The check is green and the build fails: the old app goes on, until a build works."""
    tools = tempfile.mkdtemp(dir=WORK)
    fail, real = os.path.join(tools, "fail"), shutil.which("blood")
    with open(os.path.join(tools, "blood"), "w") as f:
        f.write('#!/bin/sh\n[ "$1" = build ] && [ -e %s ] && { echo "no space for the linker" >&2; exit 1; }\nexec %s "$@"\n' % (fail, real))
    os.chmod(f.name, 0o755)
    run = Run("build", env={"PATH": tools + ":" + os.environ["PATH"]})
    run.ready()
    open(fail, "w").close()
    run.save(run.status("lost"))
    run.wait("the error of the build", lambda: "log: build failed" in run.text() and "no space for the linker" in run.text())
    need('"ok"' in run.answer() and "restarting" not in run.text(), "the old app stopped after a failed build", run)
    os.remove(fail)
    run.save(run.status("new"))
    run.ready("new")
    run.p.send_signal(signal.SIGTERM)
    run.ended()


def missing_setting():
    """A setting that the environment does not have: one clear error, then it waits."""
    run = Run("setting", start=False)
    good = run.read("kardio.toml")
    run.save(good.replace('secret_refs = []', 'secret_refs = ["env:KARDIO_LANE_NOT_SET"]', 1), "kardio.toml")
    run.start()
    run.wait("the reason and the wait", lambda: "secret_refs names is not set" in run.text() and "waiting for the next save" in run.text(), START)
    run.save(good, "kardio.toml")
    run.save(run.status("good"))
    run.ready("good")
    run.p.send_signal(signal.SIGTERM)
    run.ended()


def crash():
    """A killed app is reported, and the next save starts it again."""
    run = Run("crash")
    run.ready()
    run.wait("ready line", lambda: "server: ready" in run.text())
    for pid in run.app_pids():
        os.kill(pid, signal.SIGKILL)
    run.wait("the exit of the app", lambda: "server: exited signal 9" in run.text())
    run.save(run.status("back"))
    run.ready("back")
    run.p.send_signal(signal.SIGTERM)
    run.ended()


def busy_port():
    """A busy port is one clear error, not the end of the run."""
    with socket.socket() as taken:
        taken.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        taken.bind(("127.0.0.1", 0))
        taken.listen()
        run = Run("port", port=taken.getsockname()[1])
        run.wait("the error", lambda: "app port %d is already in use" % run.port in run.text())
        run.wait("the wait", lambda: "waiting for the next save" in run.text())
    run.save(run.status("free"))
    run.ready("free")
    run.p.send_signal(signal.SIGTERM)
    run.ended()


def hangup():
    """A closed terminal window does not leave the app behind."""
    run = Run("hup")
    run.ready()
    run.p.send_signal(signal.SIGHUP)
    run.ended()


def check_entries(run):
    """Seeds and console of the app's own models: parents first, typed values,
    the service of the app, one clear error for each mistake."""
    def call(text, *flags):
        done = subprocess.run([KARDIO, "eval", text, *flags], cwd=run.dir, env=run.env, capture_output=True, text=True, stdin=subprocess.DEVNULL)
        return done.returncode, done.stdout + done.stderr

    def seed(*args):
        out = json.loads(run.kardio("db", "seed", "--json", *args))
        return out["inserted"], out["skipped"]

    need(seed("--seed", "7") == (12, 0) and seed("--seed", "7") == (0, 12), "want 12 seeds once")
    first = call("customer.list()")[1]
    for text, want in [
        ('customer.create(name="Ann, \\"A\\"", email=ann@example.com, active=true)', "ann@example.com"),
        ('deal.create(customer_id=1, title="By hand", stage=won, amount=12.5)', "12.5"),
        ("deal.update(id=4, stage=lost)", "By hand"),
        ("deal_tag.create(deal_id=4, tag=hot, weight=-3)", "-3"),
        ("deal_tag.update(deal_id=4, tag=hot, weight=9)", "9"),
        ("app.Pricing.quote(net=200, percent=20)", "240"),
        ("deals.count()", "=> 4"),
    ]:
        code, out = call(text)
        need(code == 0 and want in out, "%s: exit %d\n%s" % (text, code, out))
    for text, want in [
        ("deal.create(customer_id=1, title=x, stage=maybe, amount=1)", "bad_args"),
        ("deal.find(nr=1)", "bad_args"),
        ("deal.find(id=99)", "eval_failed"),
        ("deal.explode()", "unknown_method"),
        ("invoice.count()", "it has customer, deal, deal_tag"),
        ("app.Pricing.quote(net=200, percent=101)", "percent is above 100"),
    ]:
        code, out = call(text)
        need(code == 1 and want in out, "%s: exit %d\n%s" % (text, code, out))
    code, out = call("deal.create(customer_id=1, title=x, stage=new, amount=1)", "--read-only")
    need(code == 1 and "kardio::console::read_only" in out, "a write in read-only mode: exit %d\n%s" % (code, out))
    need(json.loads(call("deal.count()", "--read-only", "--json")[1])["value"] == "4", "a read in read-only mode")

    # A row by hand under a seeded parent stops the reset, and stays after it.
    done = subprocess.run([KARDIO, "db", "seed", "--reset"], cwd=run.dir, env=run.env, capture_output=True, text=True)
    need(done.returncode == 1 and "kardio::db::seed_invalid" in done.stdout + done.stderr, "a reset over a row by hand: exit %d" % done.returncode)
    need(call("deal.delete(id=4)")[0] == 0, "no delete")
    need(seed("--seed", "8", "--reset") == (12, 0), "the reset did not make 12 new rows")
    after = call("customer.list()")[1]
    need("ann@example.com" in after and after.splitlines()[0] != first.splitlines()[0], "another seed, the row by hand is there:\n" + after)
    need(call("customer.delete(id=4)")[0] == 0 and seed("--seed", "7", "--reset") == (12, 0), "the last reset")


def entries():
    """The same on a SQLite file, and a session on a terminal."""
    run = Run("entries", start=False)
    run.kardio("db", "migrate")
    check_entries(run)
    master, slave = pty.openpty()
    child = subprocess.Popen([KARDIO, "console"], cwd=run.dir, env=run.env, stdin=slave, stdout=slave, stderr=slave, close_fds=True)
    os.close(slave)
    seen = b""

    def until(want):
        nonlocal seen
        end = time.time() + START
        while want not in seen:
            need(time.time() < end, "the console shows no %r:\n%s" % (want, seen.decode("utf-8", "replace")))
            if select.select([master], [], [], 1)[0]:
                seen += os.read(master, 65536)
        seen = seen[seen.index(want) + len(want):]

    until(b"kardio> ")
    for line, want in [(b"help", b"deal.count()"), (b"deal.count()", b"3"), (b"nonsense", b"kardio::console::eval_failed"), (b"user.count()", b"3")]:
        os.write(master, line + b"\n")
        until(line)
        until(want)
        until(b"kardio> ")
    os.write(master, b"q\n")
    need(child.wait(30) == 0, "the console ended with exit %s" % child.returncode)
    piped = subprocess.run([KARDIO, "console"], cwd=run.dir, env=run.env, input="deal.count()\n", capture_output=True, text=True)
    need(piped.returncode == 0 and piped.stdout == "deal.count() => 3\n", "the console in a pipe: %r" % piped.stdout)


def postgres():
    """No address: a container, migrations, the same data after a restart."""
    run = Run("pg", pg=True)
    try:
        run.ready()
        password = run.state("password")
        need(run.owned("container") and run.owned("volume"), "no container of this app", run)
        need(password and password not in run.text() + run.read(".kardio/dev/compose.yaml"), "the password is shown or in compose.yaml")
        need("migrated" in run.text(), "no migration", run)
        check_entries(run)
        run.save("CREATE TABLE notes (id BIGINT PRIMARY KEY);\n", "migrations/0003_notes.sql")
        run.save("DROP TABLE notes;\n", "migrations/0003_notes.down.sql")
        run.save(run.status("new"))
        run.ready("new")
        reset = subprocess.run([KARDIO, "dev", "reset"], cwd=run.dir, capture_output=True, text=True)
        need(reset.returncode == 1 and "kardio::dev::running" in reset.stdout + reset.stderr, "a reset under a running kardio dev: exit %d, %s" % (reset.returncode, reset.stdout + reset.stderr), run)
        run.ready("new")
        need("0003" in run.kardio("db", "status"), "a new migration did not run after a save")

        # An address of the author: no container and no migration.
        other = Run("pg-url", pg=True, env={"DATABASE_URL": "postgres://%s:%s@127.0.0.1:%s/%s" % ("kardio_dev", password, run.state("port"), "kardio_dev")})
        other.ready()
        need(not os.path.exists(os.path.join(other.dir, ".kardio/dev/compose.yaml")), "a container beside the address of the author", other)
        need("migrated" not in other.text(), "a migration on the database of the author", other)
        other.p.send_signal(signal.SIGTERM)
        other.ended()

        run.p.send_signal(signal.SIGTERM)
        run.ended()
        need(not run.owned("container") and run.owned("volume"), "after the end: want no container and the volume")
        run.start()
        run.ready("new")
        need(run.state("password") == password, "the password changed")
        need('"value":"3"' in run.kardio("eval", "health.count()", "--json"), "the rows are gone after a restart")
        os.killpg(run.p.pid, signal.SIGINT)
        run.ended()
    finally:
        remove(run)


def two_apps():
    """Two copies at once, without a flag; a reset of one leaves the other."""
    a, b = Run("pg-a", pg=True), Run("pg-b", pg=True)
    try:
        a.ready()
        b.ready()
        for port in ("app_port", "port"):
            need(a.state(port) != b.state(port), "both use the same " + port)
        for run in (a, b):
            run.kardio("eval", "health.create(status=mine)")
            run.p.send_signal(signal.SIGTERM)
            run.ended()
        # The app that does not run keeps its database: only its folder decides.
        a.kardio("dev", "prune")
        need(a.owned("volume") and b.owned("volume"), "prune deleted the database of a folder that is there")
        said = a.kardio("dev", "reset")
        need(not a.owned("volume"), "the reset left its volume and said: " + said)
        need(b.owned("volume"), "the reset deleted the volume of the other app")
        # Another program takes the saved port of the database meanwhile.
        with socket.socket() as taken:
            taken.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
            taken.bind(("127.0.0.1", int(b.state("port"))))
            taken.listen()
            b.start()
            b.ready()
            need('"value":"1"' in b.kardio("eval", "health.count()", "--json"), "the other app lost its row")
            b.p.send_signal(signal.SIGTERM)
            b.ended()
        project = b.state("project")
        os.rename(b.dir, b.dir + "-away")
        said = a.kardio("dev", "prune")
        need(project in said, "prune left the database of a folder that is gone and said: " + said)
        os.rename(b.dir + "-away", b.dir)
        need(not b.owned("volume"), "prune did not delete the volume")
    finally:
        remove(a)
        remove(b)


def bad_image():
    """A database that cannot start is one clear error; the repair goes on."""
    run = Run("pg-image", pg=True, edit=None, env={"DOCKER_CLI_HINTS": "false"})
    try:
        run.ready()
        good = run.read("kardio.toml")
        run.save(good.replace("[dev.db]", '[dev.db]\nimage = "postgres:none-such"', 1), "kardio.toml")
        run.wait("the error", lambda: "kardio dev: " in run.text() and "none-such" in run.text())
        run.save(good, "kardio.toml")
        run.save(run.status("good"))
        run.ready("good")
        run.p.send_signal(signal.SIGTERM)
        run.ended()
    finally:
        remove(run)


def remote_engine():
    """The variable of Docker or of Podman names another machine: refused, and nothing starts."""
    for name in ("DOCKER_HOST", "CONTAINER_HOST"):
        run = Run("remote-" + name.lower(), pg=True, env={name: "tcp://192.0.2.1:2375"})
        code = run.p.wait(60)
        need(code == 2 and "remote container engine" in run.text(), "%s: exit %s" % (name, code), run)
        need(not os.path.exists(os.path.join(run.dir, ".kardio/dev/compose.yaml")), name + ": a compose file was written")


def remove(run):
    """Stop this run and delete its own container and volume."""
    if run.p.poll() is None:
        run.p.terminate()
        run.p.wait(30)
    subprocess.run([KARDIO, "dev", "reset"], cwd=run.dir, capture_output=True)


def closed_pipe():
    """`kardio dev | head`: the run ends with its reader."""
    run = Run("pipe")
    run.ready()
    run.leave = True
    run.wait("the closed pipe", lambda: run.p.stdout.closed)
    run.save(run.status("new"))
    run.ended()


def terminal(stop):
    def scenario():
        run = Run("tui-" + stop, tui=True)
        run.ready()
        run.wait("the state on the screen", lambda: re.search(r"server +ready +http://127.0.0.1:%d" % run.port, run.text()))
        for row in ("check", "server", "database", "worker"):
            need(re.search(r"^ %s " % row, run.text(), re.M), "no row " + row, run)
        need(termios.tcgetattr(run.slave) != run.before, "the screen did not take the terminal", run)
        run.save(run.status("new"))
        run.ready("new")
        run.wait("the restart on the screen", lambda: "server: restarting" in run.text())
        run.save(run.status(None))
        run.wait("the red check on the screen", lambda: re.search(r"check +failed", run.text()) and "nope is not bound" in run.text())
        need('"new"' in run.answer(), "the old app stopped after a red save", run)
        shown = run.text()
        {"q": lambda: os.write(run.master, b"q"), "ctrl-c": lambda: os.write(run.master, b"\x03"), "sigterm": lambda: run.p.send_signal(signal.SIGTERM)}[stop]()
        run.ended()
        need(termios.tcgetattr(run.slave) == run.before, "the settings of the terminal are not restored")
        need(run.raw.rfind(b"\x1b[?1049l") > run.raw.rfind(b"\x1b[?1049h") > -1, "the alternate screen is still open")
        need(run.raw.rfind(b"\x1b[?25h") > run.raw.rfind(b"\x1b[?25l"), "the cursor is still hidden")
        if os.environ.get("SHOW"):
            print(shown)
    return scenario


SCENARIOS = {"entries": entries, "save": save_loop, "broken": broken_start, "build": failed_build, "setting": missing_setting, "crash": crash, "port": busy_port, "hup": hangup, "pipe": closed_pipe,
             "pg": postgres, "pg-two": two_apps, "pg-image": bad_image, "remote": remote_engine,
             "tui-q": terminal("q"), "tui-ctrl-c": terminal("ctrl-c"), "tui-sigterm": terminal("sigterm")}


def prove(name):
    began = time.time()
    try:
        SCENARIOS[name]()
        print("ok   %-12s %4.1f s" % (name, time.time() - began), flush=True)
        return True
    except Exception as why:
        print("FAIL %-12s %s: %s" % (name, type(why).__name__, why), flush=True)
        return False


if __name__ == "__main__":
    # Each scenario builds its own copy of the app; JOBS is how many at once.
    with tempfile.TemporaryDirectory(prefix="kardio-dev-loop-") as WORK:
        # The notes of `kardio dev` about its apps: the lane must not touch those of the user.
        os.environ["XDG_STATE_HOME"] = os.path.join(WORK, "state")
        with ThreadPoolExecutor(int(os.environ.get("JOBS", "3"))) as pool:
            passed = list(pool.map(prove, sys.argv[4:] or SCENARIOS))
    sys.exit(0 if all(passed) else 1)
