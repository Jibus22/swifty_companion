# Run on the phone with the 42 credentials baked in; nvim hot-reloads on save
run:
    flutter run --dart-define-from-file=.env.json --pid-file .dart_tool/flutter.pid
