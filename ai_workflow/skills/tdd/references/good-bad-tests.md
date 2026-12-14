# Test tốt / test xấu

## Test hành vi qua interface (tốt) vs test chi tiết implementation (xấu)

```dart
// TỐT: quan sát kết quả qua interface public; code của app chạy THẬT, chỉ ranh giới I/O nhận dữ liệu thử
// (Flutter: không Fake/Mock lớp lib/ – quy tắc & ví dụ: skill flutter-testing → references/rule-real-stack.md)
test('khi giỏ hàng hợp lệ thì checkout trả về trạng thái confirmed', () async {
  final server = await TestApiServer.start();          // máy chủ thử localhost, HTTP thật – tạo tình huống "thanh toán thành công"
  addTearDown(server.close);
  server.respond('POST', '/payments', json: {'status': 'approved'});
  final repo = OrderRepository(tempDatabase);          // lớp THẬT của app, lưu vào DB/thư mục tạm
  final service = CheckoutService(repo, PaymentGateway(baseUrl: server.baseUrl));   // lớp THẬT, gọi HTTP tới máy chủ thử
  final result = await service.checkout(cart);
  expect(result.status, OrderStatus.confirmed);
  expect(await repo.findById(result.id), isNotNull);   // đọc lại qua interface của repo
});

// XẤU: kiểm "cách làm" – vỡ khi refactor dù hành vi không đổi
test('checkout gọi paymentService.process', () async {
  await service.checkout(cart);
  verify(() => mockPayment.process(cart.total)).called(1);
});
```

```java
// TỐT: tạo xong đọc lại được qua interface
@Test
void createClient_khiHopLe_thiDocLaiDuoc() {
    var created = clientService.create(new ClientDTO("Alice"));
    assertThat(clientService.findOne(created.getId())).get().extracting(ClientDTO::getName).isEqualTo("Alice");
}

// XẤU: bỏ qua interface, soi thẳng bảng
@Test
void createClient_luuVaoDb() {
    clientService.create(new ClientDTO("Alice"));
    assertThat(jdbcTemplate.queryForList("select * from client where name='Alice'")).isNotEmpty();
}
```
Ngoại lệ có chủ đích: test **migration/Liquibase** hoặc **query** thì DB chính là seam.

Khi hành vi cần kiểm *chính là* "gửi event/gọi API ngoài" (biên hệ thống) thì `verify(publisher).publishEvent(argThat(...))`
là hợp lệ – đó là output quan sát được ở biên, không phải chi tiết nội bộ.

## Tautological (xấu) vs literal độc lập (tốt)

```dart
// XẤU: tính lại y như code → luôn pass
test('tổng tiền = tổng giá các dòng', () {
  final items = [Item(price: 10), Item(price: 5)];
  expect(calculateTotal(items), items.fold<int>(0, (s, i) => s + i.price));
});

// TỐT
test('tổng tiền = tổng giá các dòng', () {
  expect(calculateTotal([Item(price: 10), Item(price: 5)]), 15);
});
```

```java
// XẤU: expected lấy từ chính mapper đang test
assertThat(mapper.toDto(entity)).isEqualTo(mapper.toDto(entity));
// TỐT
assertThat(mapper.toDto(entity).getStartDate()).isEqualTo("2026-03-01");
```

## Thiết kế để dễ thay ở biên

1. **Nhận dependency, đừng tự tạo** – inject `http client`/`clock`/`repository` qua constructor.
   ```dart
   class SyncService { SyncService(this._api, {DateTime Function()? now}) : _now = now ?? DateTime.now; ... }
   ```
2. **Interface kiểu SDK thay vì một hàm fetch chung** – mỗi endpoint một method (`getUser(id)`, `createOrder(data)`),
   fake trả đúng một hình dạng, không cần `if (path == ...)` trong fake.
3. **Trả kết quả thay vì gây side effect** khi có thể (`Discount calculate(cart)` dễ test hơn `void apply(cart)`).

## Đặt tên
Tên test mô tả **điều gì** (điều kiện → kết quả), không mô tả **cách làm**:
`khi token hết hạn thì tự refresh rồi gọi lại request` thay vì `test refreshToken được gọi`.
