# Mẫu codegen ✔ (đã build_runner + analyze + test trên Flutter 3.47.8)

## Model bất biến + JSON (freezed ≥3)
```dart
import 'package:freezed_annotation/freezed_annotation.dart';

part 'user.freezed.dart';
part 'user.g.dart';

@freezed
abstract class User with _$User {
  const factory User({
    required int id,
    required String name,
    @JsonKey(name: 'avatar_url') String? avatarUrl,
    @Default(<String>[]) List<String> roles,
  }) = _User;

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);
}
```

## State dạng union (sealed) + switch
```dart
@freezed
sealed class AuthState with _$AuthState {
  const factory AuthState.loggedOut() = LoggedOut;
  const factory AuthState.loggedIn(User user) = LoggedIn;
}

final label = switch (state) {
  LoggedOut() => 'out',
  LoggedIn(:final user) => user.name,     // thiếu nhánh → lỗi biên dịch
};
```

## Test round-trip
```dart
test('User json', () {
  final u = User.fromJson({'id': 1, 'name': 'a', 'avatar_url': 'x'});
  expect(u.avatarUrl, 'x');
  expect(u.roles, isEmpty);                 // field thiếu → mặc định
  expect(u, User.fromJson(u.toJson()));     // bằng nhau theo giá trị
  expect(u.copyWith(name: 'b').name, 'b');
});
```

## Enum không crash khi server thêm giá trị
```dart
enum Plan { free, pro, @JsonValue('unknown') unknown }
// field: @JsonKey(unknownEnumValue: Plan.unknown) Plan plan
```

## build.yaml (thu hẹp phạm vi sinh)
```yaml
targets:
  $default:
    builders:
      json_serializable:
        options: { explicit_to_json: true }   # lồng object gọi toJson()
        generate_for: [lib/**]
```
`explicit_to_json: true` cần khi model chứa model khác, nếu không `toJson()` trả về object thay vì Map.
