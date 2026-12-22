# Contributing to Hive UI

Thank you for your interest in contributing to `hive_ui`!

## Getting Started

1. Fork the repository and create a branch from `main`.
2. Run `flutter pub get` in the repository root and in `example/`.
3. Make your changes with clear dartdoc comments for any new public APIs.

## Verification Checklist

Before opening a pull request, please verify:

```bash
dart format --output=none --set-exit-if-changed .
dart analyze
flutter test
cd example && flutter analyze && flutter test
```

## Reporting Bugs

Please open an issue at https://github.com/AmrSaied/hive_ui/issues with your Flutter version, Hive / Hive CE version, and reproduction steps.
