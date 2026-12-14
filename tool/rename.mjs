import { readdirSync, readFileSync, writeFileSync } from 'node:fs';

const [name, pkg, android, ios, flag] = process.argv.slice(2);
if (!/^[\p{L}\d ._-]{1,50}$/u.test(name ?? '') || !name.trim() ||
    !/^[a-z][a-z0-9_]*$/.test(pkg ?? '') ||
    !/^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$/.test(android ?? '') ||
    !/^[a-zA-Z0-9-]+(\.[a-zA-Z0-9-]+)+$/.test(ios ?? '')) {
  throw new Error('Usage: node tool/rename.mjs "App Name" dart_package android.id ios.id [--apply]');
}
const changes = new Map();
function change(path, ...pairs) {
  const original = readFileSync(path, 'utf8');
  let updated = original;
  for (const [before, after] of pairs) updated = updated.replaceAll(before, after);
  if (original !== updated) changes.set(path, updated);
}
if (!readFileSync('pubspec.yaml', 'utf8').startsWith('name: base_project')) {
  throw new Error('Run this one-time setup on the original base project.');
}
change('pubspec.yaml', ['name: base_project', 'name: ' + pkg]);
for (const dir of ['lib', 'test']) {
  for (const file of readdirSync(dir, { recursive: true })) {
    if (file.endsWith('.dart')) {
      change(dir + '/' + file, ['package:base_project/', 'package:' + pkg + '/'],
        ['Base Project', name], ['com.example.base_project', android]);
    }
  }
}
for (const locale of ['en', 'vi']) {
  change('assets/translations/' + locale + '.json', ['"Base Project"', JSON.stringify(name)]);
}
// Kotlin source paths need not match the package declared in the file.
for (const path of ['android/app/build.gradle.kts',
  'android/app/src/main/kotlin/com/example/base_project/MainActivity.kt',
  '.maestro/flows/smoke_app_launch.yaml']) {
  change(path, ['com.example.base_project', android]);
}
change('android/app/src/main/AndroidManifest.xml', ['android:label="base_project"', 'android:label="' + name + '"']);
change('ios/Runner.xcodeproj/project.pbxproj', ['com.example.baseProject', ios]);
change('ios/Runner/Info.plist', ['com.example.base_project', ios],
  ['>Base Project<', '>' + name + '<'], ['>base_project<', '>' + pkg + '<']);
for (const [path, updated] of changes) {
  console.log(flag === '--apply' ? 'Update' : 'Preview', path);
  if (flag === '--apply') writeFileSync(path, updated);
}
