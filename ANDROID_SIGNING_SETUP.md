# Настройка постоянной подписи Android

Релиз 0.1.0 подписывается постоянным ключом владельца проекта. Не коммитьте keystore в Git и не отправляйте его или пароль в чат.

## 1. Создать ключ локально

Нужен JDK 25 (keytool). Выполните команду в локальном терминале:

    keytool -genkeypair -v -keystore shattered-realms-release.keystore -storetype JKS -alias shattered-realms-release -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Shattered Realms, O=Magral, C=DE"

Задайте длинный уникальный пароль хранилища. Когда keytool запросит пароль ключа, нажмите Enter, чтобы использовать тот же пароль. Надёжно сохраните файл и пароль в двух безопасных местах. Без них будущие обновления APK с тем же application id подписать тем же сертификатом не получится.

## 2. Добавить три GitHub Actions Secrets

Откройте Settings -> Secrets and variables -> Actions -> New repository secret в Magral/Shattered-Realms.

Создайте:

- ANDROID_KEYSTORE_BASE64 — содержимое keystore в Base64 одной строкой.
- ANDROID_KEYSTORE_PASSWORD — пароль хранилища.
- ANDROID_KEY_ALIAS — shattered-realms-release.

Base64:

Linux:
    base64 -w0 shattered-realms-release.keystore

macOS:
    base64 < shattered-realms-release.keystore | tr -d '\n'

PowerShell:
    [Convert]::ToBase64String([IO.File]::ReadAllBytes("shattered-realms-release.keystore")) | Set-Clipboard

Вставьте Base64 непосредственно в поле GitHub Secret. Не помещайте его в репозиторий, issue, workflow log или чат.

## 3. Запустить публикацию

После сохранения всех трёх secrets откройте Actions -> Релиз Android 0.1.0 -> Run workflow -> main.

Workflow повторно запускает Lua-тесты, проверяет alias и keystore, собирает ARM64 APK через Defold Bob 1.14.1, проверяет сертификат через apksigner и публикует v0.1.0 с SHA-256. Повторная публикация существующего тега блокируется.

## Текущий статус

Первый автоматический запуск #1 остановился на проверке отсутствующих secrets; APK не собирался и релиз не создавался. Workflow не имеет права читать/создавать secrets через GitHub API, поэтому добавление ключа выполняет владелец в Settings.
