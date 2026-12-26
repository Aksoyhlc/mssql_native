import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:mssql_native/src/hook/desktop.dart';
import 'package:test/test.dart';

void main() {
  int elfMachine(String path) {
    final header = File(path).openSync();
    try {
      final bytes = header.readSync(20);
      return bytes[18] | bytes[19] << 8;
    } finally {
      header.closeSync();
    }
  }

  int peMachine(String path) {
    final bytes = File(path).readAsBytesSync();
    int word(int offset) => bytes[offset] | bytes[offset + 1] << 8;
    return word((word(0x3c) | word(0x3e) << 16) + 4);
  }

  test('each supported desktop target has its own payload', () {
    expect(desktopPayload(OS.linux, Architecture.x64), 'linux/');
    expect(desktopPayload(OS.linux, Architecture.arm64), 'linux/arm64/');
    expect(desktopPayload(OS.windows, Architecture.x64), 'windows/');
    expect(desktopPayload(OS.windows, Architecture.arm64), 'windows/arm64/');
    expect(desktopPayload(OS.linux, Architecture.arm), isNull);
  });

  test('the Linux payloads are built for the architecture they serve', () {
    for (final (architecture, machine) in [
      (Architecture.x64, 0x3e),
      (Architecture.arm64, 0xb7),
    ]) {
      final payload = desktopPayload(OS.linux, architecture)!;
      for (final file in [
        'lib/libmssql_native.so',
        'vendor/freetds/lib/libsybdb.so.5.1.0',
      ]) {
        expect(elfMachine('$payload$file'), machine, reason: '$payload$file');
      }
    }
  });

  test('the Windows payloads are built for the architecture they serve', () {
    for (final (architecture, machine) in [
      (Architecture.x64, 0x8664),
      (Architecture.arm64, 0xaa64),
    ]) {
      final payload = desktopPayload(OS.windows, architecture)!;
      for (final file in [
        'bin/mssql_native.dll',
        'vendor/freetds/bin/sybdb.dll',
      ]) {
        expect(peMachine('$payload$file'), machine, reason: '$payload$file');
      }
    }
  });
}
