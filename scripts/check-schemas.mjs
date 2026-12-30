#!/usr/bin/env node
// Validates saved old-release JSON outputs against their published schemas.
// Usage:
//   node scripts/check-schemas.mjs [--root <dir>] [--self-test]
import { readFileSync, readdirSync, existsSync } from "node:fs";
import { join, basename } from "node:path";

const args = process.argv.slice(2);
let root = process.cwd();
let selfTest = false;
for (let i = 0; i < args.length; i++) {
  if (args[i] === "--root") { root = args[++i]; continue; }
  if (args[i] === "--self-test") { selfTest = true; continue; }
}

function loadJson(path) {
  const raw = readFileSync(path, "utf8");
  if (raw.trim() === "") throw new Error("empty file: " + path);
  return JSON.parse(raw);
}

function resolveRef(rootSchema, ref) {
  if (!ref.startsWith("#/")) return null;
  const parts = ref.slice(2).split("/");
  let cur = rootSchema;
  for (const p of parts) {
    if (cur == null) return null;
    cur = cur[p];
  }
  return cur;
}

function typeOf(v) {
  if (v === null) return "null";
  if (Array.isArray(v)) return "array";
  if (typeof v === "boolean") return "boolean";
  if (typeof v === "string") return "string";
  if (typeof v === "number") return Number.isInteger(v) ? "integer" : "number";
  if (typeof v === "object") return "object";
  return typeof v;
}

function validate(schema, instance, rootSchema, path, errors) {
  if (!schema || typeof schema !== "object") return;
  if (schema.$ref) {
    const resolved = resolveRef(rootSchema, schema.$ref);
    if (!resolved) { errors.push(path + ": unresolved $ref " + schema.$ref); return; }
    validate(resolved, instance, rootSchema, path, errors);
    return;
  }
  if (Array.isArray(schema.anyOf)) {
    let anyOk = false;
    let firstErrors = null;
    for (const sub of schema.anyOf) {
      const subErrors = [];
      validate(sub, instance, rootSchema, path, subErrors);
      if (subErrors.length === 0) { anyOk = true; break; }
      if (!firstErrors) firstErrors = subErrors;
    }
    if (!anyOk && firstErrors) errors.push(...firstErrors);
    // still apply const/enum? handled by subschemas
    if (schema.const !== undefined || schema.enum) {
      // fall through to const/enum below
    } else {
      // if anyOf present and no type, done unless const/enum
      if (schema.const === undefined && !schema.enum) return;
    }
  }

  // const
  if (schema.const !== undefined) {
    if (instance !== schema.const) {
      errors.push(path + ": expected const " + JSON.stringify(schema.const) + ", got " + JSON.stringify(instance));
    }
  }
  // enum
  if (Array.isArray(schema.enum)) {
    if (!schema.enum.includes(instance)) {
      errors.push(path + ": expected one of " + JSON.stringify(schema.enum) + ", got " + JSON.stringify(instance));
    }
  }

  // type check
  if (schema.type) {
    const types = Array.isArray(schema.type) ? schema.type : [schema.type];
    const t = typeOf(instance);
    if (!types.includes(t)) {
      // allow integer for number
      if (!(types.includes("number") && t === "integer")) {
        errors.push(path + ": expected type " + types.join("|") + ", got " + t);
        // if type mismatch, stop deeper checks
        return;
      }
    }
  }

  // string constraints
  if (typeof instance === "string") {
    if (typeof schema.minLength === "number" && instance.length < schema.minLength) {
      errors.push(path + ": minLength " + schema.minLength);
    }
    if (typeof schema.pattern === "string") {
      const re = new RegExp(schema.pattern);
      if (!re.test(instance)) errors.push(path + ": pattern " + schema.pattern);
    }
  }
  // number constraints
  if (typeof instance === "number") {
    if (typeof schema.minimum === "number" && instance < schema.minimum) {
      errors.push(path + ": minimum " + schema.minimum);
    }
  }

  const isObj = instance !== null && typeof instance === "object" && !Array.isArray(instance);
  // object handling
  if (isObj) {
    // required
    if (Array.isArray(schema.required)) {
      for (const key of schema.required) {
        if (!(key in instance)) {
          errors.push(path + ": missing required field '" + key + "'");
        }
      }
    }
    // properties
    const props = schema.properties || {};
    for (const key of Object.keys(instance)) {
      if (Object.prototype.hasOwnProperty.call(props, key)) {
        validate(props[key], instance[key], rootSchema, path + "." + key, errors);
      } else if (schema.additionalProperties && typeof schema.additionalProperties === "object") {
        // validate unknown/additional against additionalProperties schema
        validate(schema.additionalProperties, instance[key], rootSchema, path + "." + key, errors);
      } else if (schema.additionalProperties === false) {
        errors.push(path + ": unknown field '" + key + "'");
      }
      // else tolerate
    }
  }

  // array handling
  if (Array.isArray(instance)) {
    if (schema.items) {
      instance.forEach((it, idx) => {
        validate(schema.items, it, rootSchema, path + "[" + idx + "]", errors);
      });
    }
    if (typeof schema.minItems === "number" && instance.length < schema.minItems) {
      errors.push(path + ": minItems " + schema.minItems);
    }
  }
}

function resolveSchema(schema, rootSchema) {
  if (!schema || typeof schema !== "object") return schema;
  if (schema.$ref) {
    const r = resolveRef(rootSchema, schema.$ref);
    return r ? resolveSchema(r, rootSchema) : schema;
  }
  if (Array.isArray(schema.anyOf) && schema.anyOf.length) {
    // prefer subschema that is an object type
    for (const s of schema.anyOf) {
      const r = resolveSchema(s, rootSchema);
      if (r && r.type === "object") return r;
    }
    return resolveSchema(schema.anyOf[0], rootSchema);
  }
  return schema;
}

function addUnknownWithSchema(schema, instance, rootSchema) {
  if (instance === null || typeof instance !== "object") return instance;
  const s = resolveSchema(schema || {}, rootSchema || {});
  if (Array.isArray(instance)) {
    const itemSchema = s.items;
    return instance.map(it => addUnknownWithSchema(itemSchema, it, rootSchema));
  }
  const out = {};
  const isMap = s && s.additionalProperties && typeof s.additionalProperties === "object" && !(s.properties && Object.keys(s.properties).length);
  for (const k of Object.keys(instance)) {
    const propSchema = (s.properties && s.properties[k]) ? s.properties[k] : (s.additionalProperties && typeof s.additionalProperties === "object" ? s.additionalProperties : null);
    out[k] = addUnknownWithSchema(propSchema, instance[k], rootSchema);
  }
  if (!isMap) {
    out.__unknown_field__ = 1;
  }
  return out;
}

function removeFirstRequired(schema, fixture) {
  const copy = JSON.parse(JSON.stringify(fixture));
  if (Array.isArray(schema.required) && schema.required.length) {
    delete copy[schema.required[0]];
  }
  return copy;
}

function runChecks(rootDir) {
  const schemaDir = join(rootDir, "schemas");
  const fixtureDir = join(rootDir, "schemas", "fixtures", "0.1.0");
  const files = readdirSync(schemaDir).filter(f => f.endsWith(".schema.json")).sort();
  let pairs = 0;
  const allErrors = [];
  for (const sf of files) {
    const schemaPath = join(schemaDir, sf);
    const schema = loadJson(schemaPath);
    const name = sf.replace(/\.schema\.json$/, ".json");
    const fixturePath = join(fixtureDir, name);
    if (!existsSync(fixturePath)) {
      allErrors.push(schemaPath + ": missing fixture " + fixturePath);
      continue;
    }
    let fixture;
    try { fixture = loadJson(fixturePath); }
    catch (e) { allErrors.push(fixturePath + ": " + e.message); continue; }
    if (fixture === null || typeof fixture !== "object" || Array.isArray(fixture)) {
      allErrors.push(fixturePath + ": fixture must be a non-empty JSON object");
      continue;
    }
    if (Object.keys(fixture).length === 0) {
      allErrors.push(fixturePath + ": fixture is empty object");
      continue;
    }
    const errors = [];
    validate(schema, fixture, schema, "$", errors);
    if (errors.length) {
      for (const e of errors) allErrors.push(schemaPath + " / " + fixturePath + ": " + e);
    } else {
      pairs++;
      console.log("OK  " + sf + " <-> " + name);
    }
  }
  console.log("Checked " + pairs + " schema/fixture pairs (" + files.length + " schemas).");
  if (allErrors.length) {
    console.error("FAILURES:");
    for (const e of allErrors) console.error("  " + e);
    process.exitCode = 1;
  }
  return { pairs, schemas: files.length, errors: allErrors };
}

if (selfTest) {
  // Run on a temp copy? We'll operate in-memory against root schemas/fixtures.
  const schemaDir = join(root, "schemas");
  const fixtureDir = join(root, "schemas", "fixtures", "0.1.0");
  const files = readdirSync(schemaDir).filter(f => f.endsWith(".schema.json")).sort();
  let failed = 0;
  for (const sf of files) {
    const schema = loadJson(join(schemaDir, sf));
    const name = sf.replace(/\.schema\.json$/, ".json");
    const fixture = loadJson(join(fixtureDir, name));

    // unknown fields pass
    const withUnknown = addUnknownWithSchema(schema, fixture, schema);
    const e1 = [];
    validate(schema, withUnknown, schema, "$", e1);
    if (e1.length !== 0) {
      console.error("self-test FAIL (unknown fields rejected) " + sf + ": " + e1.join("; "));
      failed++;
    }

    // missing required fails
    const missing = removeFirstRequired(schema, fixture);
    const e2 = [];
    validate(schema, missing, schema, "$", e2);
    if (e2.length === 0) {
      console.error("self-test FAIL (missing required not rejected) " + sf);
      failed++;
    }

    // wrong schema_version fails
    const wrong = JSON.parse(JSON.stringify(fixture));
    if (wrong.schema_version !== undefined) wrong.schema_version = "999";
    const e3 = [];
    validate(schema, wrong, schema, "$", e3);
    if (e3.length === 0) {
      console.error("self-test FAIL (wrong schema_version not rejected) " + sf);
      failed++;
    }
  }
  // empty/invalid fixture check: validate a non-object
  {
    const schema = loadJson(join(schemaDir, files[0]));
    const e = [];
    validate(schema, [], schema, "$", e);
    // array instance against object schema should error on type
    if (e.length === 0) { console.error("self-test FAIL (empty/array not rejected)"); failed++; }
  }
  if (failed) {
    console.error("self-test: " + failed + " failure(s)");
    process.exit(1);
  } else {
    console.log("self-test: all cases passed (" + files.length + " schemas)");
  }
} else {
  const res = runChecks(root);
  if (res.errors.length) process.exit(1);
}