# Постоянный ключ подписи Android через GitHub Actions

Репозиторий Shattered Realms приватный. Ключ создаётся непосредственно на runner GitHub Actions и сохраняется в приватном Actions artifact, не в Git, не в APK и не в логах.

## Инициализация — один раз

1. Откройте Actions -> Android signing key vault -> Run workflow.
2. Выберите mode = bootstrap.
3. Запустите workflow на main.
4. Дождитесь success и проверьте наличие artifact shattered-realms-signing-backup в запуске.

Workflow создаёт RSA-2048 JKS keystore, случайный пароль и alias shattered-realms-release. Keystore и пароль упакованы в один artifact. Это не GitHub Actions Secret: любой пользователь, имеющий доступ к Actions artifacts этого приватного репозитория, может скачать и ключ, и пароль. Удалите лишних collaborators и ограничьте доступ к репозиторию до доверенных лиц.

## Срок хранения

GitHub Actions artifacts имеют срок хранения. Backup выставлен на 90 дней. Ежемесячный schedule запускает refresh: скачивает существующий ключ, проверяет его и загружает новый backup artifact, продлевая срок хранения. Не удаляйте последний успешный vault run и его artifact вручную. Если schedule отключён или Actions долго не запускаются, backup может истечь; в таком случае не генерируйте новый ключ, пока старый не восстановлен.

## Публикация

После успешного bootstrap откройте Actions -> Релиз Android 0.1.0 -> Run workflow -> main. Релизный workflow получает последний успешный vault artifact, проверяет keystore, повторяет Lua тесты, собирает ARM64 APK через Bob, проверяет подпись и публикует APK вместе с SHA256SUMS.

## Безопасность и ограничения

- Ключ не доступен через исходники или публичный релиз, пока репозиторий остаётся private.
- Все collaborators с доступом к Actions artifacts могут извлечь ключ и пароль. Для повышенной изоляции используйте GitHub Actions Secrets или отдельный защищённый secret manager.
- Не меняйте видимость репозитория на public, пока в Actions artifacts есть signing backup.
- Ежемесячное обновление artifact не меняет сам ключ, только копирует тот же keystore и пароль в новый backup.

### Релиз Shattered Realms 0.1.0 опубликован (28.11.2026)
- GitHub Release: https://github.com/Magral/Shattered-Realms/releases/tag/v0.1.0
- ARM64 APK: `Shattered-Realms-0.1.0-arm64.apk`, 7 841 151 байт. SHA-256: `c5c6aef8b95f4ac64338912f46516a5fba8d12c32547a93d2bee65d3e92b5fca`.
- SHA256SUMS.txt приложен к релизу. Релизный workflow run #212 (46117212331) завершился success; Bob собрал, apksigner проверил подпись, GitHub создал tag v0.1.0.
- Постоянный ключ RSA-2048 находится в приватном Actions artifact `shattered-realms-signing-backup`, доступен collaborators приватного репозитория; срок текущей копии до 26.02.2027. Ежемесячный workflow обновляет backup без смены ключа. Не меняйте репозиторий на public и ограничивайте список collaborators.
- Lua CI и Defold ARM64 CI для HEAD `3922c19` прошли. Проверка на реальном устройстве остаётся за пользователем после установки.
