import { existsSync, mkdirSync, readFileSync, unlinkSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { dirname } from 'node:path';

const read = path => readFileSync(path, 'utf8');
const [env, target, flag] = process.argv.slice(2);
const android = target === 'android';
const release = env === 'prod';
const check = (condition, message) => {
  if (!condition) throw new Error(message);
};
check(['dev', 'staging', 'prod'].includes(env) && ['ios', 'android'].includes(target),
  'Usage: node tool/mobile.mjs dev|staging|prod android|ios [--check|--unsigned]');
const folder = 'config/mobile/' + env;
const json = process.env.MOBILE_CONFIG || read(folder + '/config.json');
const config = JSON.parse(json);
check(config.ENVIRONMENT === env, 'Wrong ENVIRONMENT');
const url = new URL(config.API_BASE_URL);
check(url.protocol === 'https:' && !/(^|\.)example\.com$/.test(url.hostname) &&
  !url.username && !url.password && !url.search && !url.hash, 'Invalid API_BASE_URL');
const id = android
  ? read('android/app/build.gradle.kts').match(/applicationId = "([^"]+)"/)?.[1]
  : read('ios/Runner.xcodeproj/project.pbxproj').match(/PRODUCT_BUNDLE_IDENTIFIER = ([^;]+);/)?.[1];
check(id && (!release || !id.startsWith('com.example.')), 'Configure the application ID first');
const values = {
  ENVIRONMENT: env, API_BASE_URL: config.API_BASE_URL,
  FIREBASE_PROJECT_ID: config.FIREBASE_PROJECT_ID,
  FIREBASE_SENDER_ID: config.FIREBASE_SENDER_ID,
  FIREBASE_BUCKET: config.FIREBASE_BUCKET,
};
let services;
if (android) {
  services = process.env.GOOGLE_SERVICES_JSON || read(folder + '/google-services.json');
  const { project_info: info, client } = JSON.parse(services);
  const app = client.find(c => c.client_info.android_client_info.package_name === id);
  check(app && info.project_id === values.FIREBASE_PROJECT_ID &&
    info.project_number === values.FIREBASE_SENDER_ID && info.storage_bucket === values.FIREBASE_BUCKET,
    'Android Firebase project or package mismatch');
  values.FIREBASE_APP_ID = app.client_info.mobilesdk_app_id;
  values.FIREBASE_API_KEY = app.api_key[0].current_key;
} else {
  check(id === config.IOS_BUNDLE_ID && /^\d+$/.test(config.APP_STORE_ID), 'Check IOS_BUNDLE_ID and APP_STORE_ID');
  values.APP_STORE_ID = config.APP_STORE_ID;
  values.FIREBASE_APP_ID = config.IOS_FIREBASE_APP_ID;
  values.FIREBASE_API_KEY = config.IOS_FIREBASE_API_KEY;
}
for (const [key, value] of Object.entries(values)) {
  check(typeof value === 'string' && value.trim(), 'Missing ' + key);
}
check(values.FIREBASE_APP_ID.startsWith('1:' + values.FIREBASE_SENDER_ID + ':' + target + ':'),
  'Firebase app ID does not match the selected project');
if (flag === '--check') process.exit(0);
const mode = release ? 'release' : 'debug';
const overlay = 'android/app/src/' + mode + '/google-services.json';
const defines = '.dart_tool/mobile-' + target + '-' + process.pid + '.json';
mkdirSync('.dart_tool', { recursive: true });
writeFileSync(defines, JSON.stringify(values), { flag: 'wx' });
let created = false;
try {
  if (android) {
    mkdirSync(dirname(overlay), { recursive: true });
    check(!existsSync(overlay), 'Refusing to overwrite ' + overlay);
    writeFileSync(overlay, services, { flag: 'wx' });
    created = true;
  }
  const args = ['build', android ? (release ? 'appbundle' : 'apk') :
    (release && flag !== '--unsigned' ? 'ipa' : 'ios'),
    '--' + mode, '--dart-define-from-file=' + defines];
  if (release) args.push('--obfuscate', '--split-debug-info=' +
    (android ? 'build/app/outputs/symbols' : 'build/ios/outputs/symbols'));
  if (!android && flag === '--unsigned') args.push('--no-codesign');
  const result = spawnSync('flutter', args, { shell: process.platform === 'win32', stdio: 'inherit' });
  if (result.error) throw result.error;
  process.exitCode = result.status ?? 1;
} finally {
  if (created) unlinkSync(overlay);
  unlinkSync(defines);
}
