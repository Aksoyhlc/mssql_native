# Migrating from 0.2.0 to 1.0.0

This guide covers `mssql_native`, `mssql_orm` and `mssql_orm_dev`. Upgrade the
packages you use together:

```yaml
dependencies:
  mssql_native: ^1.0.0
  mssql_orm: ^1.0.0
dev_dependencies:
  mssql_orm_dev: ^1.0.0
```

| Change | What you do |
|---|---|
| Connections are encrypted by default | [Configure certificate trust](#1-configure-certificate-trust) |
| A transaction the server rolled back refuses further work | [Review code that catches errors inside a transaction](#2-review-errors-caught-inside-a-transaction) |
| The generator encrypts its own connection | [Set a TLS variable and regenerate](#3-update-the-generator) |

## 1. Configure certificate trust

In 0.2.0 the default was `MssqlEncryption.off`: only the login packet was
encrypted. The default is now `MssqlEncryption.require`, and this includes
connection strings without `Encrypt`. Without certificate trust, the connection
is refused with an `MssqlTlsException`.

If your code already sets `encryption` or `Encrypt`, that setting still
applies.

Add `tls` to the existing `initialize` call:

```dart
await MssqlRuntime.instance.initialize(
  tls: const MssqlTlsTrust(certificateAuthorityFile: 'sql-ca.pem'),
);
```

The file holds the certificate authority in PEM format. For a self-signed
server certificate, it holds that certificate. If the certificate names a
different host than the one you connect to, also pass `expectedHostname`.

`MssqlTlsTrust.system()` uses OpenSSL's default paths, which are normally empty
on Windows, iOS and Android. Use a PEM file there. In a Flutter application,
`MssqlTlsTrust.installPemBundle` writes one from an asset; the
[README](../README.md#certificates-in-a-flutter-application) has the full example.

If you cannot get the certificate yet, encrypt without checking it. This does
not protect against someone who can intercept the connection:

```dart
await MssqlRuntime.instance.initialize(
  tls: const MssqlTlsTrust.insecureNoVerification(),
);
```

To keep the 0.2.0 behaviour, turn encryption off for the connection. Queries
and results then travel in the clear:

```dart
final connection = await MssqlConnection.connect(
  host: 'sql.example.com',
  database: 'warehouse',
  username: 'app',
  password: password,
  encryption: MssqlEncryption.off,
);
```

In a connection string, write `Encrypt=false`.

## 2. Review errors caught inside a transaction

With `XACT_ABORT ON`, the default, SQL Server rolls the whole transaction back
when a statement fails. In 0.2.0 the driver did not notice. If the callback
caught the error and continued, later statements ran outside the transaction
and stayed committed.

In 1.0.0 every later statement and the commit throw a `StateError`, and
`tx.isDoomed` is true. Code that lets the error leave the callback needs no
change.

Look for this pattern:

```dart
await connection.transaction((tx) async {
  await tx.execute(insertOrder);
  try {
    await tx.execute(insertNotification);
  } on MssqlException {
    // 0.2.0 continued here, outside the transaction.
  }
  await tx.execute(updateStock); // 1.0.0: StateError
});
```

Choose one:

- **The whole transaction should fail.** Remove the `try`/`catch`.
- **The failed step is optional.** Put it in a savepoint and open the
  connection with `xactAbort: false`:

```dart
final connection = await MssqlConnection.open(
  const MssqlConnectionConfig(
    host: 'sql.example.com',
    database: 'warehouse',
    username: 'app',
    password: password,
    sessionOptions: MssqlSessionOptions(xactAbort: false),
  ),
);

await connection.transaction((tx) async {
  await tx.execute(insertOrder);
  try {
    await tx.savepoint(() async {
      await tx.execute(insertNotification);
    });
  } on MssqlException {
    // Only the notification was rolled back.
  }
  await tx.execute(updateStock);
});
```

If an application on 0.2.0 used the first pattern, check its data: some writes
may have been saved without the rest of their transaction.

The driver checks the transaction after a failed statement. It does not detect
a `ROLLBACK` that your own SQL runs successfully.

### In `mssql_orm`

`getOrCreate` inside a transaction throws `MssqlUniqueConflictException` when
the row already exists, because the failed insert rolled the transaction back.
Call it outside the transaction, or open the connection with
`xactAbort: false`.

## 3. Update the generator

`connection.encrypt` in `tool/mssql_orm.yaml` now defaults to `require`.
Commands that connect to the database need one of these variables:

| Variable | Effect |
|---|---|
| `MSSQL_TLS_CA=/path/ca.pem` | verify against a PEM file |
| `MSSQL_TLS_SYSTEM=1` | verify against OpenSSL's default paths |
| `MSSQL_TLS_INSECURE=1` | encrypt without verifying |

To connect without encryption, set `encrypt: off` under `connection`. Set the
variable in CI as well if it runs these commands.

Then regenerate and commit the result. The generated files carry the new
generator version:

```console
dart run mssql_orm_dev:doctor --connect
dart run mssql_orm_dev:snapshot
dart run mssql_orm_dev:generate
```

## Workarounds you can remove

- `returnRows: false` on `createMany`, if you added it because the call failed.
- Separate inserts in place of `createGraph` for rows with a required foreign
  key.
- On Windows, restarting the process to change certificate trust. A new `tls`
  value now takes effect after `shutdown()` and `initialize()`.
