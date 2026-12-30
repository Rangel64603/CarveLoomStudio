# CarveLoom Studio Privacy Policy

**Effective date:** 30 December 2026  
**App:** CarveLoom Studio 1.0.0  
**Platforms:** Windows, Linux, macOS, Android  
**Publisher:** Rangel Strashimirov  
**Contact:** Rangel.Strashimirov@gmail.com

## 1. Summary

CarveLoom Studio is designed to work without an account and without sending
personal data to the publisher. It has no advertising, no analytics, no
tracking, no crash-reporting SDK and no user profile system. Images, text,
settings and license data are processed on the device. On Android, license
purchases are processed by Google Play; Google's handling of payment and
account data is governed by Google's own privacy policy.

## 2. Data we do not collect

We do not collect, sell, rent or share:

- names, email addresses, phone numbers or postal addresses;
- account credentials;
- contacts, calendars or messages;
- photos, camera or microphone data;
- advertising identifiers or device fingerprinting data;
- location data;
- usage analytics, telemetry or crash reports.

The app does not create user accounts and does not require a login.

## 3. Data processed locally on your device

To provide its features, CarveLoom Studio reads and stores the following data
locally:

- images and text files you select with the system file picker;
- image edits, job settings, machine profile, work origin and limit-switch
  settings;
- trial start and last-seen timestamps;
- an offline license key, if you activate one, and the licensee/plan details
  contained in it;
- on Android, a Google Play purchase order identifier and purchase timestamp,
  if you buy the one-time license through Google Play.

These items stay in the app's private storage on the device. They are not sent
to the publisher. On Android, cloud backup and device-to-device data transfer
are disabled for the app.

Images and text are processed in memory for preview and G-code generation. The
app does not upload them, index them or use them to train any model. The app
does not automatically save your imported artwork to permanent storage.

## 4. Machine connections

The app connects only when you choose a connection:

- **USB:** serial port names and USB device metadata are read locally to let
  you select the controller.
- **Wi-Fi:** the app connects to the host and port you enter. It does not
  discover, store or transmit to other network hosts.
- **Bluetooth LE:** scan results (advertised name, device identifier and signal
  strength) are used transiently to let you choose a BLE UART device. They are
  not sent to the publisher. A Bluetooth identifier can be personal data under
  some laws; it is processed only on your device and only for the connection
  you request.

Machine status, coordinates and G-code are exchanged directly with the
controller you select. The publisher operates no relay, cloud service or
telemetry endpoint for these connections.

## 5. Network use

The app uses the network only when you:

- connect to a laser controller over a local Wi-Fi TCP or WebSocket address;
- scan for or connect to a BLE device;
- on Android, connect to Google Play Billing to load, buy or restore the
  one-time license;
- tap "Buy license", a support link, the project page, the privacy-policy link
  or the safety guide.

Those links open your default browser or mail app. The destination website or
mail provider then applies its own privacy policy. The app itself does not send
your artwork, usage data or personal data as part of opening a link. Google
Play Billing is provided by Google; the app sends only the product/product
identifier and purchase request needed to complete or restore the license.

## 6. License and trial

License verification is performed offline with an Ed25519 signature. The app
does not contact a license server. Trial dates and license keys are stored only
on the device. The trial is per installation; clearing the app's data or
reinstalling may start a new trial. A license key can be re-entered after a
reinstall.

On Android you can buy the one-time license through Google Play Billing.
Google Play processes the payment and any payment data; the app receives only
the product, order and purchase-time information needed to unlock the license.
The local entitlement is stored on the device so the app can work offline;
Google Play can restore the purchase after a reinstall or on another device
using the same Google account. A manual offline license key remains available
as an alternative.

On Windows and macOS, the default "Buy license" link opens the publisher's
email app or a purchase page configured by the publisher. Any payment or
pre-sale information you send through that channel is handled by the relevant
email or payment provider. The app itself does not process card data.

## 7. Permissions

Depending on the platform and feature you use, the app requests:

- **Internet:** to reach a Wi-Fi laser controller on your local network.
- **Bluetooth scan/connect:** to find and use a BLE UART adapter.
- **Location (Android 11 and older only):** Android requires location permission
  for BLE scans on those versions. The app does not use location for any other
  purpose.
- **USB host access:** to communicate with a USB serial laser controller.
- **Google Play Billing (Android):** to load, purchase and restore the
  one-time license. Payment and account data are handled by Google Play;
  see Google's privacy policy.

File access is granted only through the system file picker to the files you
explicitly choose. The app does not request access to all files, contacts,
camera, microphone or photos.

## 8. Children

CarveLoom Studio is a technical laser-control tool. It is not directed at
children under 13 and does not knowingly collect data from children.

## 9. Your choices

You can delete locally stored app data by clearing the app's storage or
uninstalling it. This removes settings, trial timestamps and the locally stored
license key and Google Play purchase record. On Android, the Google Play
purchase remains associated with your Google account and can be restored from
the license screen after reinstalling. There is no server-side account or data
store operated by the publisher to delete.

## 10. Changes

If the app's data practices change, this policy will be updated in the
repository and the effective date above will be changed. The app version to
which the policy applies is stated at the top.

## 11. Contact

For privacy questions, use the project page at
<https://github.com/Rangel64603/carveloom-studio> or write to
<Rangel.Strashimirov@gmail.com>.

---

# Декларация за поверителност на CarveLoom Studio

**В сила от:** 30 декември 2026 г.  
**Приложение:** CarveLoom Studio 1.0.0  
**Платформи:** Windows, Linux, macOS, Android  
**Издател:** Rangel Strashimirov  
**Контакт:** Rangel.Strashimirov@gmail.com

## 1. Обобщение

CarveLoom Studio е проектирано да работи без акаунт и без изпращане на лични
данни към издателя. Приложението няма реклами, аналитични инструменти,
проследяване, SDK за отчети за сривове или потребителски профили. Изображенията,
текстът, настройките и лицензните данни се обработват на устройството. На Android
покупките на лиценз се обработват от Google Play; обработката на платежни и
акаунтни данни от Google се урежда от политиката за поверителност на Google.

## 2. Данни, които не събираме

Не събираме, продаваме, наемаме и не споделяме:

- имена, имейл адреси, телефонни номера или пощенски адреси;
- данни за акаунти и пароли;
- контакти, календари или съобщения;
- снимки, камера или микрофон;
- рекламни идентификатори или данни за отпечатък на устройството;
- данни за местоположение;
- статистика за използване, телеметрия или отчети за сривове.

Приложението не създава потребителски акаунти и не изисква вход.

## 3. Данни, обработвани локално на вашето устройство

За да предоставя функциите си, CarveLoom Studio прочита и съхранява локално:

- изображения и текстови файлове, които избирате чрез системния избор на
  файлове;
- настройки за редактиране, задачи, машинен профил, работно начало и крайни
  изключватели;
- начална и последна дата на пробния период;
- офлайн лицензен ключ, ако активирате такъв, и съдържащите се в него данни
  за лицензополучател и план;
- на Android — идентификатор на поръчката от Google Play и дата на покупката,
  ако купите еднократния лиценз през Google Play.

Тези данни остават в частното хранилище на приложението на устройството и не се
изпращат към издателя. На Android резервното копиране в облак и трансферът
между устройства са изключени за приложението.

Изображенията и текстът се обработват в паметта за визуализация и генериране на
G-код. Приложението не ги качва, не ги индексира и не ги използва за обучение
на модели. То не запазва автоматично внесените изображения в постоянно
хранилище.

## 4. Връзка с машината

Приложението се свързва само когато изберете връзка:

- **USB:** имената на серийни портове и USB метаданните се четат локално, за да
  изберете контролера.
- **Wi-Fi:** приложението се свързва с хоста и порта, които въведете. То не
  открива, не съхранява и не изпраща данни към други мрежови хостове.
- **Bluetooth LE:** резултатите от сканирането (име, идентификатор и сила на
  сигнала) се използват временно, за да изберете BLE UART устройство. Те не се
  изпращат към издателя. bluetooth идентификаторът може да е лични данни по
  някои закони; той се обработва само на вашето устройство и само за
  заявената от вас връзка.

Състоянието на машината, координатите и G-кодът се обменят директно с избрания
контролер. Издателят не поддържа сървър, релей или телеметрична услуга за тези
връзки.

## 5. Използване на мрежата

Приложението използва мрежата само когато:

- се свързвате с лазерен контролер през локален Wi-Fi TCP или WebSocket адрес;
- сканирате или се свързвате с BLE устройство;
- на Android се свързвате с Google Play Billing, за да заредите, купите или
  възстановите еднократния лиценз;
- натиснете „Купи лиценз“, връзка за поддръжка, страницата на проекта, връзката
  за поверителност или ръководството за безопасност.

Тези връзки отварят браузъра или имейл приложението по подразбиране. Уебсайтът
или имейл доставчикът тогава прилага своята политика за поверителност. Самото
приложение не изпраща ваши изображения, данни за използване или лични данни при
отваряне на връзка. Google Play Billing се предоставя от Google; приложението
изпраща само необходимите данни за продукта и покупката, за да завърши или
възстанови лиценза.

## 6. Лиценз и пробен период

Проверката на лиценза се извършва офлайн с Ed25519 подпис. Приложението не се
свързва с лицензен сървър. Датите на пробния период и лицензните ключове се
съхраняват само на устройството. Пробният период е за конкретна инсталация;
изтриването на данните или преинсталирането може да започне нов пробен период.
Лицензният ключ може да се въведе отново след преинсталиране.

На Android можете да купите еднократния лиценз чрез Google Play Billing.
Google Play обработва плащането и данните за него; приложението получава само
информацията за продукта, поръчката и времето на покупката, необходима за
отключване на лиценза. Локалното право на ползване се съхранява на устройството,
за да работи приложението офлайн; Google Play може да възстанови покупката след
преинсталиране или на друго устройство със същия Google акаунт. Ръчното въвеждане
на офлайн лицензен ключ остава като алтернатива.

На Windows и macOS връзката „Купи лиценз“ по подразбиране отваря имейл
приложението или страница за покупка, зададена от издателя. Всякаква платежна
или предпродажбена информация, която изпратите по този канал, се обработва от
съответния имейл или платежен доставчик. Приложението не обработва данни за
карти.

## 7. Разрешения

В зависимост от платформата и функцията приложението иска:

- **Интернет:** за достъп до Wi-Fi лазерен контролер в локалната мрежа.
- **Bluetooth сканиране/свързване:** за намиране и използване на BLE UART
  адаптер.
- **Местоположение (само Android 11 и по-стари):** Android изисква разрешение за
  местоположение за BLE сканиране в тези версии. Приложението не използва
  местоположението за други цели.
- **USB host достъп:** за комуникация с USB сериен лазерен контролер.
- **Google Play Billing (Android):** за зареждане, покупка и възстановяване на
  еднократния лиценз. Платежните и акаунтните данни се обработват от Google
  Play; вижте политиката за поверителност на Google.

Достъпът до файлове се дава само чрез системния избор на файлове и само за
файловете, които изрично изберете. Приложението не иска достъп до всички файлове,
контакти, камера, микрофон или снимки.

## 8. Деца

CarveLoom Studio е технически инструмент за управление на лазер. Той не е
предназначен за деца под 13 години и не събира съзнателно данни от деца.

## 9. Вашите избори

Можете да изтриете локално съхранените данни, като изчистите хранилището на
приложението или го деинсталирате. Това премахва настройките, датите на пробния
период, съхранения локално лицензен ключ и локалния запис за покупка от Google
Play. На Android покупката в Google Play остава свързана с Google акаунта ви и
може да се възстанови от екрана за лиценз след преинсталиране. Няма сървърен
акаунт или сървърно хранилище, поддържани от издателя, които да се изтриват.

## 10. Промени

Ако практиките за обработка на данни се променят, тази политика ще бъде
актуализирана в хранилището и датата на влизане в сила по-горе ще бъде сменена.
Версията на приложението, за която важи политиката, е посочена в началото.

## 11. Контакт

За въпроси относно поверителността използвайте страницата на проекта
<https://github.com/Rangel64603/carveloom-studio> или пишете на
<Rangel.Strashimirov@gmail.com>.
