# Подготовка подписи Android 0.2.0

Публичный репозиторий не хранит keystore в Git или Actions artifacts. Релизный workflow читает signing credentials только из GitHub Actions Secrets. Никогда не публикуйте файл ключа, пароль или Base64 в issue, логах либо чате.

## Сохранить совместимость обновления

Для обновления поверх 0.1.4 нужен тот же ключ, которым подписан APK [Shattered Realms 0.1.4](https://github.com/Magral/Shattered-Realms/releases/tag/v0.1.4). Не создавайте новый ключ, если старый доступен.

В настройках репозитория откройте **Settings → Secrets and variables → Actions** и добавьте или обновите:

- `ANDROID_KEYSTORE_BASE64` — Base64 исходного keystore одной строкой.
- `ANDROID_KEYSTORE_PASSWORD` — пароль keystore.
- `ANDROID_KEY_ALIAS` — alias прежнего сертификата (для текущего ключа: `shattered-realms-release`).

Для Base64 используйте локально:

Linux:
```sh
base64 -w0 shattered-realms-release.keystore
```

macOS:
```sh
base64 < shattered-realms-release.keystore | tr -d '\n'
```

PowerShell:
```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("shattered-realms-release.keystore"))
```

Вставляйте значения прямо в поле GitHub Secret; не сохраняйте результат Base64 в репозитории.

## Условия публикации

Workflow **«Релиз Android 0.2.0»** запускается вручную из `main`. Он требует одновременно отметить проверку на Poco X8 Pro и подтвердить публикацию. До сборки workflow запускает тесты Lua, проверяет keystore и сравнивает его сертификат с подписью APK 0.1.4. При несовпадении сертификата сборка и публикация останавливаются.

APK собирается во временном каталоге, проверяется через `apksigner` и публикуется только как часть стабильного GitHub Release `v0.2.0`. Резервная копия ключа в Actions artifacts для публичного репозитория не используется.

На текущем этапе workflow ещё не готов к запуску: `game.project` должен быть обновлён до `0.2.0` только после завершения релизной проверки. Не запускайте его до этого и до проверки на устройстве.
