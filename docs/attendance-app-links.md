# Ссылки посещаемости UTS Mobile

QR преподавателя содержит ссылку вида `https://<домен>/checkin?s=<sessionIdEnc>&t=<token>`. Веб‑кабинет берёт домен из собственного адреса. `s` содержит зашифрованный идентификатор занятия, `t` содержит 16 символов Base64URL. Срок действия и принадлежность токена занятию проверяет существующий API посещаемости. Без установленного приложения та же ссылка открывает существующую веб‑страницу.

| Окружение | Origin для API и QR |
| --- | --- |
| Production (по умолчанию) | `https://uts.kuam.kz` |
| Staging | `https://staging-mobile.uts.kuam.kz` |

Android и iOS регистрируют точный путь `/checkin` для обоих доменов. Поскольку у сборок один идентификатор и общая нативная конфигурация, ОС может открыть приложение по ссылкам обоих доменов. Dart передаёт токен в API только при совпадении окружения ссылки с `API_BASE_URL` и `QR_ORIGIN`. Неизвестная или смешанная конфигурация отключает обработку внешних ссылок.

## Запуск приложения

`QR_ORIGIN` по умолчанию наследует `API_BASE_URL`. Для этих окружений достаточно указать адрес API. В локальном стенде, где встроенный сканер читает QR отдельного веб‑кабинета, укажите его origin явно через `QR_ORIGIN`.

```sh
# Production
flutter run --dart-define=API_BASE_URL=https://uts.kuam.kz

# Staging
flutter run --dart-define=API_BASE_URL=https://staging-mobile.uts.kuam.kz
```

## Файлы ассоциации

Для каждого домена подготовьте копии двух общих шаблонов. Идентификатор приложения и маршрут в обоих окружениях одинаковы. Реквизиты подписи подставляются отдельно для каждого домена.

- [assetlinks.json](attendance-app-links/assetlinks.json) использует Android Application ID `kz.kuam.uts.mobile`. Замените `REPLACE_WITH_ANDROID_SIGNING_CERT_SHA256` отпечатком сертификата установленной сборки в формате из 32 пар HEX через двоеточие. Для staging можно использовать отдельный тестовый сертификат, для production укажите сертификат распространяемой production-сборки.
- [apple-app-site-association](attendance-app-links/apple-app-site-association) использует Bundle Identifier `kz.kuam.uts.mobile`. Для App ID включите Associated Domains в Apple Developer и используйте provisioning profile с этой возможностью. Замените `REPLACE_WITH_APP_ID_PREFIX` префиксом из `application-identifier` подписанного Runner. Уточните Team ID в Apple Developer и проверьте префикс по подписанному приложению, так как у старых App ID они могут различаться.

### Как получить отпечаток Android

Из `android/` запустите `./gradlew :app:signingReport` или `./gradlew.bat :app:signingReport` в Windows. Для прямой установки используйте SHA‑256 сертификата, которым подписан выдаваемый APK. Локальная release‑конфигурация проекта сейчас использует debug‑подпись. Для APK, уже собранного другим процессом, отпечаток показывает `apksigner verify --print-certs <файл.apk>`.

Для Google Play используйте SHA‑256 из **App signing key certificate** в Play Console. Upload key служит для загрузки в магазин. Опубликуйте только отпечатки, которым этот домен должен разрешать открытие ссылок. Для нескольких одобренных сертификатов добавьте отдельный элемент массива для каждого. [Документация Android](https://developer.android.com/training/app-links/configure-assetlinks)

## Размещение в Nginx

После подстановки реквизитов разместите production-файлы в `/var/www/uts/.well-known/`, staging-файлы в `/var/www/uts-staging/.well-known/`. Добавьте `map` в контекст `http` и подключите оба `location` к существующим HTTPS‑блокам `server` для двух доменов. Все четыре адреса должны быть доступны публично через HTTPS с действительным сертификатом и возвращать `200` и `Content-Type: application/json` без авторизации и перенаправлений.

```nginx
# В http
map $host $uts_app_links_root {
    default                    /var/www/uts-app-links-empty;
    uts.kuam.kz                /var/www/uts;
    staging-mobile.uts.kuam.kz /var/www/uts-staging;
}

# В обоих HTTPS server
location = /.well-known/assetlinks.json {
    root $uts_app_links_root;
    types { }
    default_type application/json;
    try_files $uri =404;
}

location = /.well-known/apple-app-site-association {
    root $uts_app_links_root;
    types { }
    default_type application/json;
    try_files $uri =404;
}
```

Проверьте конфигурацию `nginx -t`. После применения проверьте заголовки и JSON в теле GET. Если пришёл `3xx`, уберите перенаправление с точного адреса.

```sh
curl -fsS -D - https://uts.kuam.kz/.well-known/assetlinks.json
curl -fsS -D - https://uts.kuam.kz/.well-known/apple-app-site-association
curl -fsS -D - https://staging-mobile.uts.kuam.kz/.well-known/assetlinks.json
curl -fsS -D - https://staging-mobile.uts.kuam.kz/.well-known/apple-app-site-association
```

## Проверка на телефонах

### Android

На физическом устройстве с Android 12+ и установленной подписанной сборкой выполните команды. Сброс в первой строке предназначен для тестового устройства. После повторной проверки дождитесь `verified` для домена, который доверяет сертификату установленной сборки.

```sh
adb shell pm set-app-links --package kz.kuam.uts.mobile 0 all
adb shell pm verify-app-links --re-verify kz.kuam.uts.mobile
adb shell pm get-app-links kz.kuam.uts.mobile
adb shell "am start -a android.intent.action.VIEW -c android.intent.category.BROWSABLE -d 'https://uts.kuam.kz/checkin?s=invalid&t=invalid'"
adb shell "am start -a android.intent.action.VIEW -c android.intent.category.BROWSABLE -d 'https://staging-mobile.uts.kuam.kz/checkin?s=invalid&t=invalid'"
```

Команды `am start` проверяют выбор приложения операционной системой с заведомо невалидным токеном. Другие пути сайта должны открываться в браузере. Для сквозной проверки используйте свежий QR тестового занятия в штатной камере телефона. На Android 11 и ниже автоматическая проверка требует совпадения файла ассоциации со сборкой на всех зарегистрированных доменах. При раздельных сертификатах автоматическое открытие на этих версиях может быть недоступно. [Проверка Android App Links](https://developer.android.com/training/app-links/verify-applinks)

### iOS

Установите на физический iPhone подписанную profile или release сборку, чтобы проверить холодный запуск вне инструментов Flutter. Убедитесь, что entitlements содержит `applinks:uts.kuam.kz` и `applinks:staging-mobile.uts.kuam.kz`, а значение `application-identifier` совпадает с идентификатором в AASA проверяемого домена. На macOS его показывает `codesign -d --entitlements :- /path/to/Runner.app`. Дайте Apple CDN время получить AASA. Для обоих доменов откройте ссылку из Notes и свежий QR стандартной камерой. Прямой ввод URL в строку Safari не проверяет Universal Links. [Apple Associated Domains](https://developer.apple.com/documentation/xcode/supporting-associated-domains), [TN3155](https://developer.apple.com/documentation/technotes/tn3155-debugging-universal-links)

На обеих платформах повторите проверку с завершённым процессом, в фоне и на открытом приложении. Проверьте вход студента после сканирования, разблокировку App Lock, повторную доставку ссылки, истечение срока QR и отказ в разрешении геолокации. Проверьте, что ссылка другого окружения не отправляет запрос отметки, даже если ОС её открыла. Проверьте веб‑сценарий на устройстве без приложения. Используйте новое тестовое занятие или серверный тестовый сценарий, если предыдущий прогон уже зарегистрировал присутствие.
