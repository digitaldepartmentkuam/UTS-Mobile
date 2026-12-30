# Test contract: how to try signing on staging

The app signs any document template from documents-api. This page sets up a **test** contract.
It has no legal force; use test data only.

## 1. Server (staging)

1. `documents-api` is deployed and `SIGEX_TRIAL=true` is set (the free tier allows about 40 signatures a month).
2. On the admin page «Сервер → Мобильное приложение», open exactly these addresses:
   - `/api/documents/me`
   - `/api/documents/catalog`
   - `/api/documents/services`

   Leave «только этот адрес» **unticked** for all of them, otherwise the lists open but the documents do not.
3. The staff member who creates templates has `documents.templates.manage`.

## 2. Accounts

- **The test student's name in UTS must be your real full name**, as in your EDS. UTS checks the key's owner
  against the IIN, or against the full name when the account has no IIN. A different IIN is refused; a different
  name waits until a staff member approves it on «Проверка ЭЦП», and the document then shows a warning.
- The student needs a group and an educational programme, or the template cannot be filled.
- The university signer is a staff account whose name matches that person's EDS.
- The student must be 18 or older: parent signing is not built.

## 3. Template (website → Документы → Шаблоны)

| Setting | Value |
|---|---|
| Name | `ТЕСТ: Договор на оказание образовательных услуг` |
| Layout | generated (text) |
| Audience | students |
| Addressee (header) | none |
| Author signs | **on** (the student signs first) |
| Signer | a specific person: the university representative, role `Университет` |

Inputs (typed by the student, all required): `Адрес`, `Номер удостоверения`, `Стоимость (тест)`.

Text:

```
ТЕСТОВЫЙ ДОКУМЕНТ. Не имеет юридической силы.

Учреждение «Кокшетауский университет имени Абая Мырзахметова» (далее «Университет») и {author.full} (далее «Студент») составили настоящий тестовый договор.

1. Университет организует обучение Студента по образовательной программе {author.programme}, шифр {author.programmeCode}.

2. Стоимость обучения за один учебный год (тестовое значение): {Стоимость (тест)} тенге.

3. Адрес Студента: {Адрес}. Удостоверение личности №: {Номер удостоверения}.

4. Договор вступает в силу с момента подписания обеими сторонами.

{date.long}
```

Publish the template.

## 4. Try it

1. Run the app against staging:
   ```bash
   flutter run --dart-define=API_BASE_URL=https://staging-mobile.uts.kuam.kz
   ```
2. Sign in as the test student → «Учёба» → «Документы» → «Услуги» → the test contract.
3. Fill in the fields, preview, send.
4. The app leads to signing: the first time it links your EDS, then it signs. eGov mobile must be on the phone
   (or scan the QR with another phone).
5. The university signer signs on the website.
6. In the app, the document can be shared as a signed PDF after the last signature.

## Before this becomes the real contract

- The full approved text (ask for the Word file).
- The price, contract number and student's IIN filled by the server, **not typed by the student**.
- A check that the university signs with the university's EDS (the server only checks the person).
- A parent's signature for students under 18.
- A SIGEX agreement and EDS enabled on production.
- A document type for contracts (templates can only be «Заявление» today).
