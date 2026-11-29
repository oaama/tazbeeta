// Inlines dash_v5.js into worker.mjs between the v5-dash markers.
import fs from "node:fs";
const p = new URL("./worker.mjs", import.meta.url).pathname;
let s = fs.readFileSync(p, "utf8");
const js = fs.readFileSync(new URL("./dash_v5.js", import.meta.url), "utf8");
const block = "// <v5-dash>\nadmin_default = (function (h, x) { const k = h.indexOf('setLang(lang);\\n</script>'); return k < 0 ? h : h.slice(0, k) + x + '\\n' + h.slice(k); })(admin_default, " + JSON.stringify(js) + ");\n// </v5-dash>\n";
if (s.includes("// <v5-dash>")) s = s.replace(/\/\/ <v5-dash>[\s\S]*?\/\/ <\/v5-dash>\n/, () => block);
else s = s.replace("// public/reset.html\n", () => block + "\n// public/reset.html\n");
fs.writeFileSync(p, s);
console.log("ok");
