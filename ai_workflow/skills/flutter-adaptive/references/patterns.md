# Mẫu adaptive

## Lớp kích thước + shell điều hướng ✔ (analyze + widget test trên Flutter 3.47.8)
```dart
enum WindowClass { compact, medium, expanded }

WindowClass windowClassOf(double width) =>
    width < 600 ? WindowClass.compact : width < 840 ? WindowClass.medium : WindowClass.expanded;

class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({super.key, required this.body});
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final cls = windowClassOf(MediaQuery.sizeOf(context).width);
    return Scaffold(
      body: Row(children: [
        if (cls != WindowClass.compact)
          NavigationRail(
            extended: cls == WindowClass.expanded,
            selectedIndex: 0,
            destinations: const [
              NavigationRailDestination(icon: Icon(Icons.home), label: Text('Home')),
              NavigationRailDestination(icon: Icon(Icons.settings), label: Text('Settings')),
            ],
          ),
        Expanded(child: body),
      ]),
      bottomNavigationBar: cls == WindowClass.compact
          ? NavigationBar(selectedIndex: 0, destinations: const [
              NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
              NavigationDestination(icon: Icon(Icons.settings), label: 'Settings'),
            ])
          : null,
    );
  }
}
```
Thực tế: dùng **một** danh sách đích (model) để sinh cả hai kiểu, và `selectedIndex`/`onDestinationSelected` nối với router.

## Giới hạn chiều rộng nội dung (◻ chưa chạy riêng)
```dart
Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: content))
```

## Master-detail (◻ chưa chạy riêng)
```dart
LayoutBuilder(builder: (context, c) => c.maxWidth >= 840
    ? Row(children: [SizedBox(width: 360, child: list), const VerticalDivider(width: 1), Expanded(child: detail)])
    : list /* chạm item → đẩy màn chi tiết */);
```

## Hover + phím tắt (web/desktop) (◻ chưa chạy riêng)
```dart
Shortcuts(
  shortcuts: {LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyK): const ActivateIntent()},
  child: Actions(actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => openSearch())}, child: child),
);
```
Mục tiêu chạm/hover luôn có trạng thái focus nhìn thấy (`FocusableActionDetector`).
