// Renders the app images used by the website from the real widgets, then
// converts them to WebP. See docs/site/README.md.
import { spawn } from "node:child_process";
import { mkdirSync, readdirSync, rmSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

import sharp from "sharp";

const root = fileURLToPath(new URL("../..", import.meta.url));
const renderDir = path.join(root, "build/app_images");
const outDir = path.join(root, "docs/site/public/images/app");

rmSync(renderDir, { force: true, recursive: true });
mkdirSync(renderDir, { recursive: true });
await render();

rmSync(outDir, { force: true, recursive: true });
mkdirSync(outDir, { recursive: true });
for (const file of readdirSync(renderDir)) {
  const name = path.basename(file, ".png");
  const { height, size, width } = await sharp(path.join(renderDir, file))
    .webp({ effort: 6, lossless: true })
    .toFile(path.join(outDir, `${name}.webp`));
  console.log(`${name}.webp ${width}x${height}, ${Math.ceil(size / 1024)} KB`);
}

// The flutter-tester device loads real fonts, unlike `flutter test`, but keeps
// running after the last test, so stop it once the summary appears.
function render() {
  return new Promise((resolve, reject) => {
    const flutter = spawn(
      "flutter",
      [
        "run",
        "--device-id=flutter-tester",
        "--show-test-device",
        "--no-hot",
        `--dart-define=OUT=${renderDir}`,
        "--target=tool/site/app_images/app_images_test.dart",
      ],
      { cwd: root, stdio: ["ignore", "pipe", "inherit"] },
    );
    const timer = setTimeout(() => flutter.kill(), 180_000);
    let output = "";
    let passed = false;
    flutter.stdout.on("data", (data) => {
      process.stdout.write(data);
      output += data;
      passed ||= output.includes("All tests passed!");
      if (passed || output.includes("Some tests failed.")) flutter.kill();
    });
    flutter.on("error", reject);
    flutter.on("close", () => {
      clearTimeout(timer);
      if (passed) resolve();
      else reject(new Error("The app images did not render."));
    });
  });
}
