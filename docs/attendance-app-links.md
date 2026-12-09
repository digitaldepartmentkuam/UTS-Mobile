# Ссылки посещаемости UTS Mobile

QR преподавателя содержит `https://uts.kuam.kz/checkin?s=<sessionIdEnc>&t=<token>`. Веб‑кабинет берёт домен из собственного адреса. `s` содержит зашифрованный идентификатор занятия, `t` содержит 16 символов Base64URL. Срок действия и принадлежность токена занятию проверяет существующий API посещаемости. Без установленного приложения та же ссылка открывает существующую веб‑страницу.

Клиент принимает App Links и Universal Links только на Android и iOS. Поддерживается точный путь `/checkin` на `uts.kuam.kz`, когда `API_BASE_URL` и `QR_ORIGIN` указывают на `https://uts.kuam.kz`. В staging маршруты пока не зарегистрированы. Для подключения нужен подтверждённый публичный HTTPS‑домен веб‑кабинета преподавателя, соответствующий API окружения, и файлы ассоциации на этом домене.

## Файлы ассоциации

- [assetlinks.json](attendance-app-links/assetlinks.json) использует Android Application ID `kz.kuam.uts.mobile`. Замените `REPLACE_WITH_ANDROID_SIGNING_CERT_SHA256` отпечатком сертификата установленной сборки в формате из 32 пар HEX через двоеточие.
- [apple-app-site-association](attendance-app-links/apple-app-site-association) использует Bundle Identifier `kz.kuam.uts.mobile`. Для App ID включите Associated Domains в Apple Developer и используйте provisioning profile с этой возможностью. Замените `REPLACE_WITH_APP_ID_PREFIX` префиксом из `application-identifier` подписанного Runner. Уточните Team ID в Apple Developer и проверьте префикс по подписанному приложению, так как у старых App ID они могут различаться.

### Как получить отпечаток Android

Из `android/` запустите `./gradlew :app:signingReport` или `./gradlew.bat :app:signingReport` в Windows. Для прямой установки используйте SHA‑256 сертификата, которым подписан выдаваемый APK. Локальная release‑конфигурация проекта сейчас использует debug‑подпись. Для APK, уже собранного другим процессом, отпечаток показывает `apksigner verify --print-certs <файл.apk>`.

Для Google Play используйте SHA‑256 из **App signing key certificate** в Play Console. Upload key служит для загрузки в магазин. Опубликуйте только отпечатки, которым этот домен должен разрешать открытие ссылок. Для нескольких одобренных сертификатов добавьте отдельный элемент массива для каждого. [Документация Android](https://developer.android.com/training/app-links/configure-assetlinks)

## Размещение в Nginx

После замены placeholders разместите оба файла в `/var/www/uts/.well-known/`. Добавьте следующие маршруты внутри существующего HTTPS‑блока `server` для `uts.kuam.kz`. Оба адреса должны быть доступны публично через HTTPS с действительным сертификатом и возвращать `200` и `Content-Type: application/json` без авторизации и перенаправлений.

```nginx
location = /.well-known/assetlinks.json {
    default_type application/json;
    alias /var/www/uts/.well-known/assetlinks.json;
}

location = /.well-known/apple-app-site-association {
    default_type application/json;
    alias /var/www/uts/.well-known/apple-app-site-association;
}
```

Проверьте конфигурацию `nginx -t`. После применения проверьте заголовки и JSON в теле GET. Если пришёл `3xx`, уберите перенаправление с точного адреса.

```sh
curl -fsS -D - https://uts.kuam.kz/.well-known/assetlinks.json
curl -fsS -D - https://uts.kuam.kz/.well-known/apple-app-site-association
```

## Проверка на телефонах

### Android

На физическом устройстве с Android 12+ и установленной подписанной сборкой выполните команды. Сброс в первой строке предназначен для тестового устройства. После повторной проверки дождитесь `uts.kuam.kz: verified`.

```sh
adb shell pm set-app-links --package kz.kuam.uts.mobile 0 all
adb shell pm verify-app-links --re-verify kz.kuam.uts.mobile
adb shell pm get-app-links kz.kuam.uts.mobile
adb shell "am start -a android.intent.action.VIEW -c android.intent.category.BROWSABLE -d 'https://uts.kuam.kz/checkin?s=invalid&t=invalid'"
```

Последняя команда использует заведомо невалидный токен и проверяет выбор приложения операционной системой, не создавая отметку. Другие пути сайта должны открываться в браузере. Для сквозной проверки используйте свежий QR тестового занятия в штатной камере телефона. [Проверка Android App Links](https://developer.android.com/training/app-links/verify-applinks)

### iOS

Установите на физический iPhone подписанную profile или release сборку, чтобы проверить холодный запуск вне инструментов Flutter. Убедитесь, что в её entitlements есть `applinks:uts.kuam.kz`, а значение `application-identifier` совпадает с идентификатором в AASA. На macOS его показывает `codesign -d --entitlements :- /path/to/Runner.app`. Дайте Apple CDN время получить AASA. Откройте ссылку из Notes и свежий QR стандартной камерой. Прямой ввод URL в строку Safari не проверяет Universal Links. [Apple Associated Domains](https://developer.apple.com/documentation/xcode/supporting-associated-domains), [TN3155](https://developer.apple.com/documentation/technotes/tn3155-debugging-universal-links)

На обеих платформах повторите проверку с завершённым процессом, в фоне и на открытом приложении. Проверьте вход студента после сканирования, разблокировку App Lock, повторную доставку той же ссылки, истечение срока QR и отказ в разрешении геолокации. Проверьте веб‑сценарий на устройстве без приложения. Используйте новое тестовое занятие или серверный тестовый сценарий, если предыдущий прогон уже зарегистрировал присутствие.
