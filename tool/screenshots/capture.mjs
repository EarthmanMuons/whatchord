// Takes the store and website screenshots on temporary simulators and an
// Android emulator. See tool/screenshots/README.md.
import { execFile, spawn } from "node:child_process";
import {
  copyFileSync,
  existsSync,
  mkdirSync,
  rmSync,
  writeFileSync,
} from "node:fs";
import { homedir } from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { promisify } from "node:util";

const root = fileURLToPath(new URL("../..", import.meta.url));
const outDir = path.join(root, "build/screenshots");
const siteDir = path.join(root, "docs/site/public/images");
const bundleId = "com.earthmanmuons.whatchord";
const target = "tool/screenshots/app.dart";
const iosApp = "build/ios/iphonesimulator/Runner.app";
const sdk = process.env.ANDROID_HOME ?? `${homedir()}/Library/Android/sdk`;
const url = "http://127.0.0.1:8765";
const adbSerial = "emulator-5590";

const storeScenes = [
  "1-home",
  "2-key",
  "3-explore-chord",
  "4-explore-scale",
  "5-enter-notes",
  "6-why",
];
// Tablets already explain the chord on the main page.
const tabletScenes = storeScenes.filter((scene) => scene !== "6-why");
// Every Android tablet picture is already landscape.
const ipadScenes = [...tabletScenes, "7-landscape"];
const siteScenes = [
  "real_time",
  "whatkey",
  "why_this_chord",
  "explore_modes",
  "theme-light",
  "theme-dark",
  "theme-colorful",
  "status-light",
  "status-dark",
];

// 9:41 on the day of the first iPhone, which iPads show beside the time.
const clock = new Date(2007, 0, 9, 9, 41).toISOString();

const exec = promisify(execFile);
const run = async (command, args, options) =>
  (await exec(command, args, { cwd: root, maxBuffer: 1 << 28, ...options }))
    .stdout;
const simctl = (...args) => run("xcrun", ["simctl", ...args]);
const adb = (...args) =>
  run(`${sdk}/platform-tools/adb`, ["-s", adbSerial, ...args]);
const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

// Undoes whatever is running if the script is interrupted.
let cleanUp = async () => {};
for (const signal of ["SIGINT", "SIGTERM"]) {
  process.once(signal, () => cleanUp().finally(() => process.exit(1)));
}

const jobs = {
  iphone: () => ios("iphone", "iPhone 18 Pro Max"),
  ipad: () => ios("ipad", "iPad Pro 13-inch (M5)"),
  android,
  videos: film,
  graphic,
};
// Drawn without a device, and with no scenes to choose from.
const extras = ["videos", "graphic"];
const allScenes = {
  iphone: [...storeScenes, ...siteScenes],
  ipad: ipadScenes,
  "android-phone": storeScenes,
  "android-tablet": tabletScenes,
};

// Anything that is not a device names scenes: "2-key", "key", or "2", and
// "theme" for every look.
const chosen = process.argv.slice(2);
const isNamedBy = (scene, word) => {
  const bare = scene.replace(/^\d-/, "");
  return (
    [scene, bare, scene.match(/^\d/)?.[0]].includes(word) ||
    [`${word}-`, `${word}_`].some((start) => bare.startsWith(start))
  );
};
const words = chosen.filter((word) => !jobs[word]);
const list = [
  `Devices: ${Object.keys(jobs).join(", ")}`,
  "Scenes:",
  ...[...new Set(Object.values(allScenes).flat())].map((scene) => {
    const shownOn = Object.keys(allScenes).filter((device) =>
      allScenes[device].includes(scene),
    );
    return `  ${scene.padEnd(18)}${shownOn.join(", ")}`;
  }),
].join("\n");
if (chosen.includes("--list")) {
  console.log(list);
  process.exit();
}
// All the parts of the theme picture have to match.
if (words.some((word) => /^theme-/.test(word))) words.push("theme");
const unknown = words.filter(
  (word) =>
    !Object.values(allScenes)
      .flat()
      .some((scene) => isNamedBy(scene, word)),
);
if (unknown.length) fail(`Unknown name: ${unknown.join(", ")}`);
const scenesFor = (device) =>
  words.length
    ? allScenes[device].filter((scene) =>
        words.some((word) => isNamedBy(scene, word)),
      )
    : allScenes[device];
const hasWork = (name) =>
  extras.includes(name)
    ? !words.length || chosen.includes(name)
    : Object.keys(allScenes).some(
        (device) => device.startsWith(name) && scenesFor(device).length,
      );

// Beside scenes, these add to the pictures instead of leaving out the devices.
const devices = chosen.filter(
  (name) => jobs[name] && !(words.length && extras.includes(name)),
);
if (devices.includes("iphone")) devices.push("videos");
const names = Object.keys(jobs).filter(
  (name) =>
    (!devices.length || devices.includes(name) || chosen.includes(name)) &&
    hasWork(name),
);
if (!names.length) fail("Those devices do not show those scenes.");

if (names.some((name) => name.startsWith("ip"))) await buildIos();
// One at a time: together they overload the computer.
for (const name of names) await jobs[name]();
await updateSite();

function fail(message) {
  console.error(`${message}\n\n${list}`);
  process.exit(1);
}

async function buildIos() {
  console.log("Building for iOS");
  // Xcode reads the entry point from here, so put the app's own back.
  const files = ["Generated.xcconfig", "flutter_export_environment.sh"].map(
    (file) => path.join(root, "ios/Flutter", file),
  );
  const saved = files.filter(existsSync);
  const copy = (file) => path.join(outDir, path.basename(file));
  mkdirSync(outDir, { recursive: true });
  for (const file of saved) copyFileSync(file, copy(file));
  cleanUp = async () => {
    for (const file of saved) {
      copyFileSync(copy(file), file);
      rmSync(copy(file));
    }
  };
  try {
    await run("flutter", [
      ...["build", "ios", "--simulator", "--debug", `--target=${target}`],
    ]);
    // iPads only turn to landscape on request for full-screen apps.
    await run("plutil", [
      ...["-replace", "UIRequiresFullScreen", "-bool", "true"],
      `${iosApp}/Info.plist`,
    ]);
    await run("codesign", ["--force", "--sign", "-", iosApp]);
  } finally {
    await cleanUp();
    cleanUp = async () => {};
  }
}

async function ios(name, model) {
  const device = (await simctl("create", `WhatChord ${name}`, model)).trim();
  cleanUp = async () => {
    await simctl("shutdown", device).catch(() => {});
    await simctl("delete", device);
  };
  try {
    await simctl("bootstatus", device, "-b");
    if (name === "ipad") {
      // Windowed apps have a resize mark in the corner.
      for (const setting of [
        "SBChamoisWindowingEnabled",
        "SBMedusaMultitaskingEnabled",
      ]) {
        await simctl(
          ...["spawn", device, "defaults", "write", "com.apple.springboard"],
          ...[setting, "-bool", "false"],
        );
      }
      await simctl("shutdown", device);
      await simctl("bootstatus", device, "-b");
    }
    await setStatusBar(device);
    await simctl("install", device, iosApp);
    await simctl("launch", device, bundleId);
    await photograph(name, async (file) => {
      await simctl("io", device, "screenshot", file);
      if (name === "iphone") {
        await addIsland(device, file);
        await clearCorner(file);
      }
      if (name === "ipad") await turnUpright(file);
    });
  } finally {
    await cleanUp();
    cleanUp = async () => {};
  }
}

async function setStatusBar(device) {
  await simctl(
    ...["status_bar", device, "override"],
    ...["--dataNetwork", "wifi", "--wifiMode", "active", "--wifiBars", "3"],
    ...["--cellularMode", "active", "--cellularBars", "4"],
    ...["--operatorName", "", "--batteryState", "discharging"],
    ...["--batteryLevel", "100"],
  );
  // On its own, because together with the rest it gets the wrong weekday.
  await simctl("status_bar", device, "override", "--time", clock);
}

// Copies the Dynamic Island from a masked picture, which alone shows it but
// also blackens the rounded corners.
async function addIsland(device, file) {
  const masked = `${file}.masked.png`;
  const { width, height } = await size(file);
  const [long, across] = [150, 400];
  const areas =
    width > height
      ? [
          [long, across, 30, (height - across) / 2],
          [long, across, width - long - 30, (height - across) / 2],
        ]
      : [[across, long, (width - across) / 2, 30]];
  // The simulator sometimes leaves the island out.
  await until(async () => {
    await simctl("io", device, "screenshot", "--mask=black", masked);
    for (const [w, h, x, y] of areas) {
      const middle = `%[pixel:p{${x + w / 2},${y + h / 2}}]`;
      const color = await run("magick", [masked, "-format", middle, "info:"]);
      if (/^(black|gray\(0\)|s?rgba?\(0,0,0(,1)?\))$/.test(color.trim())) {
        return true;
      }
    }
    return false;
  }, "Timed out waiting for the Dynamic Island.");
  await run("magick", [
    file,
    ...areas.flatMap(([w, h, x, y]) => [
      ...["(", masked, "-crop", `${w}x${h}+${x}+${y}`, "+repage", ")"],
      ...["-geometry", `+${x}+${y}`, "-composite"],
    ]),
    file,
  ]);
  rmSync(masked);
}

// The iPhone simulator draws a dark speck in one corner of the screen. Covers it
// with what is beside it.
async function clearCorner(file) {
  const { width, height } = await size(file);
  const landscape = width > height;
  const from = landscape ? width - 13 : 8;
  const to = landscape ? width - 5 : 0;
  await run("magick", [
    ...[file, "(", "+clone", "-crop", `5x5+${from}+0`, "+repage", ")"],
    ...["-geometry", `+${to}+0`, "-composite", file],
  ]);
}

// iPads may photograph landscape pages lying on their side.
async function turnUpright(file) {
  const { width, height } = await size(file);
  if (file.includes("landscape") && width < height) {
    await run("magick", [file, "-rotate", "90", file]);
  }
}

async function size(file) {
  const [width, height] = (
    await run("magick", ["identify", "-format", "%w %h", file])
  )
    .split(" ")
    .map(Number);
  return { width, height };
}

async function android() {
  console.log("Building for Android");
  await run("flutter", [
    ...["build", "apk", "--debug", "--target-platform", "android-arm64"],
    `--target=${target}`,
  ]);
  const avd = (await run(`${sdk}/emulator/emulator`, ["-list-avds"]))
    .trim()
    .split("\n")
    .at(-1);
  if (!avd) throw new Error("Create an Android emulator first.");
  // Everything below would otherwise change an emulator someone else started.
  if ((await run(`${sdk}/platform-tools/adb`, ["devices"])).includes(adbSerial))
    throw new Error(`${adbSerial} is already running. Close it first.`);
  // Read-only, so nothing done here is saved to the emulator.
  const emulator = spawn(
    `${sdk}/emulator/emulator`,
    [
      ...["-avd", avd, "-port", adbSerial.split("-")[1], "-read-only"],
      ...["-no-snapshot", "-no-window", "-no-audio", "-no-boot-anim"],
    ],
    { stdio: "ignore" },
  );
  let quit = false;
  emulator.once("exit", () => (quit = true));
  cleanUp = async () => void emulator.kill();
  try {
    await until(async () => {
      if (quit) return true;
      return (
        (await adb("shell", "getprop", "sys.boot_completed")).trim() === "1"
      );
    });
    if (quit) throw new Error("The Android emulator could not start.");
    await adb("install", "-r", "build/app/outputs/flutter-apk/app-debug.apk");
    await adb("forward", "tcp:8765", "tcp:8765");
    await adb("shell", "settings", "put", "global", "sysui_demo_allowed", "1");
    // Google Play takes at most twice as tall as wide.
    for (const [name, size, density] of [
      ["android-phone", "1080x2160", "420"],
      ["android-tablet", "2560x1600", "320"],
    ]) {
      if (!scenesFor(name).length) continue;
      await adb("shell", "am", "force-stop", bundleId);
      await adb("shell", "wm", "size", size);
      await adb("shell", "wm", "density", density);
      await sleep(4000);
      await demoStatusBar();
      // After a fresh start, the emulator's own Wi-Fi symbol stays beside this
      // one until the second time.
      await demo("exit");
      await sleep(1000);
      await demoStatusBar();
      await adb(
        ...["shell", "am", "start", "-n", `${bundleId}/.MainActivity`],
        // The emulator's default, OpenGL, leaves large letters jagged.
        ...["--es", "impeller-backend", "vulkan"],
      );
      await photograph(name, async (file) => {
        const png = await run(
          `${sdk}/platform-tools/adb`,
          ["-s", adbSerial, "exec-out", "screencap", "-p"],
          { encoding: "buffer" },
        );
        writeFileSync(file, png);
      });
      // Its icons would stay behind at the next size, beside the new ones.
      await demo("exit");
    }
  } finally {
    await cleanUp();
    cleanUp = async () => {};
  }
}

function demo(command, ...extras) {
  return adb(
    ...["shell", "am", "broadcast", "-a", "com.android.systemui.demo"],
    ...["-e", "command", command, ...extras],
  );
}

async function demoStatusBar() {
  await demo("enter");
  await demo("clock", "-e", "hhmm", "0941");
  await demo("battery", "-e", "level", "100", "-e", "plugged", "false");
  await demo(
    ...["network", "-e", "wifi", "show", "-e", "level", "4"],
    ...["-e", "fully", "true"],
  );
  await demo("notifications", "-e", "visible", "false");
}

async function photograph(name, shoot) {
  const dir = path.join(outDir, name);
  if (!words.length) rmSync(dir, { force: true, recursive: true });
  mkdirSync(dir, { recursive: true });
  await until(async () => (await fetch(`${url}/info`)).ok);
  for (const scene of scenesFor(name)) {
    const response = await fetch(`${url}/${scene}`);
    if (!response.ok) throw new Error(`${scene}: ${await response.text()}`);
    const file = path.join(dir, `${scene}.png`);
    await shoot(file);
    // The App Store turns away pictures with transparency, and its iPhone slot
    // takes 6.3-inch screens, which are almost exactly the same shape.
    const forStore = name === "iphone" && storeScenes.includes(scene);
    const resize = forStore ? ["-resize", "1206x2622!"] : [];
    await run("magick", [file, "-alpha", "off", ...resize, "-strip", file]);
    console.log(`${name}/${scene}.png`);
  }
}

async function until(ready, problem = "Timed out waiting to start.") {
  const deadline = Date.now() + 120_000;
  while (true) {
    if (await ready().catch(() => false)) return;
    if (Date.now() > deadline) throw new Error(problem);
    await sleep(500);
  }
}

// Films the videos without a device, under the status bar the iPhone showed.
async function film() {
  const bar = (look) => path.join(outDir, `status-${look}.png`);
  const strip = (look) => [
    path.join(outDir, `iphone/status-${look}.png`),
    ...["-crop", "1320x186+0+0", "+repage", "-colorspace", "Gray"],
  ];
  const lift = (color) => [
    ...["-background", color, "-alpha", "shape", "-resize", "50%"],
  ];
  // Only the light page shows the black island, so the dark bar borrows it.
  await run("magick", [
    ...strip("light"),
    "-negate",
    ...lift("black"),
    bar("light"),
  ]);
  await run("magick", [
    ...["(", ...strip("dark"), ...lift("white"), ")"],
    ...["(", bar("light"), "-crop", "200x93+230+0", "+repage", ")"],
    ...["-geometry", "+230+0", "-composite", bar("dark")],
  ]);
  await render("videos_test.dart");
}

async function graphic() {
  await render("graphic_test.dart");
  const file = path.join(outDir, "feature-graphic.png");
  // Google Play turns away graphics with transparency.
  await run("magick", [file, "-alpha", "off", "-strip", file]);
  console.log("feature-graphic.png");
}

// Runs one of the scripts that draw the app without a device.
async function render(file) {
  mkdirSync(outDir, { recursive: true });
  await new Promise((resolve, reject) => {
    const flutter = spawn(
      "flutter",
      [
        ...["run", "--device-id=flutter-tester", "--show-test-device"],
        ...["--no-hot", `--dart-define=OUT=${outDir}`],
        `--target=tool/screenshots/${file}`,
      ],
      { cwd: root, stdio: ["ignore", "pipe", "inherit"] },
    );
    cleanUp = async () => void flutter.kill();
    let output = "";
    let passed = false;
    // The tester keeps running after the last test.
    flutter.stdout.on("data", (data) => {
      output += data;
      passed ||= output.includes("All tests passed!");
      if (passed || output.includes("Some tests failed.")) flutter.kill();
    });
    flutter.on("error", reject);
    flutter.on("close", () => {
      cleanUp = async () => {};
      if (passed) resolve();
      else reject(new Error(`${file} failed.\n${output}`));
    });
  });
}

// Replaces the website's copies of what was just taken.
async function updateSite() {
  const taken = names.includes("iphone") ? scenesFor("iphone") : [];
  const shot = (name) => path.join(outDir, "iphone", `${name}.png`);
  for (const name of [
    "real_time",
    "whatkey",
    "why_this_chord",
    "explore_modes",
  ].filter((name) => taken.includes(name))) {
    await run("magick", [
      shot(name),
      ...["-strip", "-quality", "90", path.join(siteDir, `${name}.webp`)],
    ]);
  }
  // A script from toolbox-envy that joins the pictures along diagonals.
  if (taken.some((name) => name.startsWith("theme-"))) {
    await run("diagmerge", [
      // The long middle part needs more area to look as large as the others.
      ...["--shares", "28,43,29"],
      shot("theme-light"),
      shot("theme-dark"),
      shot("theme-colorful"),
      path.join(siteDir, "theme_modes.webp"),
    ]);
  }
  if (!names.includes("videos")) return;
  for (const name of ["real_time", "explore_modes"]) {
    copyFileSync(
      path.join(outDir, `${name}.mp4`),
      path.join(siteDir, `${name}.mp4`),
    );
  }
}
