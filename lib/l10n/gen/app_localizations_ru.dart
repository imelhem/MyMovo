// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get aboutFooter =>
      'myMovo работает без сети. Экспортируйте резервную копию в любой момент, чтобы сохранить собственную копию своих данных.';

  @override
  String get aboutHighlightsLocalBody =>
      'Автомобили, топливо, расходы, записи о ТО, напоминания и фотографии записываются в приватное хранилище приложения на этом устройстве.';

  @override
  String get aboutHighlightsLocalTitle => 'Только на вашем устройстве';

  @override
  String get aboutHighlightsNoAccountsBody =>
      'Не нужны адрес электронной почты, номер телефона и пароль, поэтому нет личного профиля, который мог бы утечь.';

  @override
  String get aboutHighlightsNoAccountsTitle => 'Без аккаунта и регистрации';

  @override
  String get aboutHighlightsNoCollectionBody =>
      'Разработчик не получает вашу базу данных, фотографии или резервные копии. Google AdMob обрабатывает рекламные данные устройства, сети и взаимодействий согласно разделу «Реклама и конфиденциальность».';

  @override
  String get aboutHighlightsNoCollectionTitle =>
      'Разработчик не собирает ничего';

  @override
  String get aboutHighlightsNoTrackingBody =>
      'Приложение Android использует Google AdMob для показа неперсонализированной рекламы. Google может обрабатывать IP-адреса, идентификаторы устройства или рекламы, взаимодействия с объявлениями и диагностические данные для показа рекламы, измерения эффективности и предотвращения мошенничества с учётом ваших настроек. Записи об автомобилях, номера, маршруты, фотографии и резервные копии не передаются в AdMob. При необходимости согласие запрашивается до инициализации рекламы. Настройки конфиденциальности рекламы можно открыть в настройках приложения, когда они доступны. Политика Google: https://policies.google.com/privacy';

  @override
  String get aboutHighlightsNoTrackingTitle => 'Реклама и конфиденциальность';

  @override
  String get aboutHighlightsIntro =>
      'Записи об автомобилях остаются на этом устройстве. Реклама в Android отдельно использует сервисы Google; записи не передаются в AdMob.';

  @override
  String get aboutPolicyEffectiveDate =>
      'Дата вступления в силу: 6 ноября 2026 года';

  @override
  String get aboutPolicyIntro =>
      'Эта политика описывает локальные данные автомобилей и рекламный сервис Google AdMob в приложении Android.';

  @override
  String get aboutPolicySectionsAccessBody =>
      'Только к тому, что вы ему даёте, и только когда вы это делаете: к локальному хранилищу — чтобы сохранять записи; к системе уведомлений — чтобы показывать созданные вами напоминания; к камере или фотогалерее — когда вы добавляете фотографию; и к буферу обмена — когда вы используете действие «Поделиться» в отчёте, оно копирует текст отчёта, который вы хотите отправить. Для базовых функций приложения никакие разрешения не нужны.';

  @override
  String get aboutPolicySectionsAccessTitle => 'К чему приложение имеет доступ';

  @override
  String get aboutPolicySectionsBackupsBody =>
      'Экспорт — это один зашифрованный файл, место для которого вы выбираете сами: файлы на устройстве или загрузки в браузере. Его можно защитить паролем: файл шифруется алгоритмом AES-256-GCM, а ключ выводится из вашего пароля с помощью PBKDF2-HMAC-SHA256 за 600 000 итераций. У разработчика нет копии файла, он не может его открыть и не может восстановить забытый пароль.';

  @override
  String get aboutPolicySectionsBackupsTitle => 'Резервные копии и экспорт';

  @override
  String get aboutPolicySectionsChangesBody =>
      'Если в будущей версии изменится обращение с данными, этот текст обновится вместе с приложением и изменится дата вступления в силу выше. Версия, которая начала бы отправлять ваши данные, стала бы другим продуктом, и её не выпустили бы незаметно в виде небольшого обновления.';

  @override
  String get aboutPolicySectionsChangesTitle => 'Изменения этой политики';

  @override
  String get aboutPolicySectionsChildrenBody =>
      'myMovo — универсальный журнал автомобиля, и он намеренно не собирает личные данные ни от кого, включая детей, потому что не собирает личные данные вообще.';

  @override
  String get aboutPolicySectionsChildrenTitle => 'Дети';

  @override
  String get aboutPolicySectionsCollectionBody =>
      'Разработчик не получает вашу базу данных, фотографии или резервные копии. Google AdMob обрабатывает рекламные данные устройства, сети и взаимодействий согласно разделу «Реклама и конфиденциальность».';

  @override
  String get aboutPolicySectionsCollectionTitle => 'Что собирает разработчик';

  @override
  String get aboutPolicySectionsDeletionBody =>
      'Вы можете удалить любую запись, список, чек-лист или автомобиль прямо в приложении. Удаление приложения стирает его приватное хранилище. В браузере очистка данных сайта удаляет всё, что сохранило приложение. Экспортированные резервные копии — обычные файлы, удаляйте их с устройства или из папки загрузок, когда захотите.';

  @override
  String get aboutPolicySectionsDeletionTitle => 'Как удалить данные';

  @override
  String get aboutPolicySectionsMultiDeviceBody =>
      'Поскольку нет ни аккаунта, ни сервера, данные не синхронизируются автоматически между устройствами или браузерами. Чтобы перенести данные, экспортируйте резервную копию на одном устройстве и восстановите её на другом. Храните пароль надёжно: без него файл не откроет никто, включая вас.';

  @override
  String get aboutPolicySectionsMultiDeviceTitle =>
      'Устройства и перенос данных';

  @override
  String get aboutPolicySectionsNoTrackingBody =>
      'Приложение Android использует Google AdMob для показа неперсонализированной рекламы. Google может обрабатывать IP-адреса, идентификаторы устройства или рекламы, взаимодействия с объявлениями и диагностические данные для показа рекламы, измерения эффективности и предотвращения мошенничества с учётом ваших настроек. Записи об автомобилях, номера, маршруты, фотографии и резервные копии не передаются в AdMob. При необходимости согласие запрашивается до инициализации рекламы. Настройки конфиденциальности рекламы можно открыть в настройках приложения, когда они доступны. Политика Google: https://policies.google.com/privacy';

  @override
  String get aboutPolicySectionsNoTrackingTitle =>
      'Реклама и конфиденциальность';

  @override
  String get aboutPolicySectionsNotificationsBody =>
      'Напоминания хранятся в вашей локальной базе данных, а уведомления планирует операционная система на вашем устройстве. Текст уведомления берётся из созданных вами напоминаний. Ничего не отправляется на сервер, а отключение уведомлений в настройках устройства не влияет на остальную работу приложения.';

  @override
  String get aboutPolicySectionsNotificationsTitle =>
      'Напоминания и уведомления';

  @override
  String get aboutPolicySectionsPermissionsBody =>
      'Разрешение на уведомления необязательно и запрашивается, чтобы показывать напоминания. Доступ к камере и фотографиям запрашивается только в момент добавления фотографии. Любое разрешение можно отозвать в настройках устройства в любой момент; приложение продолжит работать, будет отключена только затронутая функция.';

  @override
  String get aboutPolicySectionsPermissionsTitle => 'Разрешения';

  @override
  String get aboutPolicySectionsPhotosBody =>
      'Прикреплённые фотографии считываются с вашего устройства, сохраняются в приватном хранилище приложения и привязываются к вашим записям. Они никогда не загружаются в сеть. Удаление записи или удаление приложения стирает их.';

  @override
  String get aboutPolicySectionsPhotosTitle => 'Фотографии и вложения';

  @override
  String get aboutPolicySectionsPurchasesBody =>
      'Google Play обрабатывает подписки. RevenueCat проверяет покупки и получает анонимный идентификатор пользователя, историю покупок, статус подписки и техническую информацию об устройстве. Записи автомобилей, фотографии, PIN и содержимое резервных копий не передаются RevenueCat. Покупки можно восстановить с тем же аккаунтом Google Play. Управлять подпиской и отменять её можно в Google Play.';

  @override
  String get aboutPolicySectionsPurchasesTitle => 'Покупки Pro';

  @override
  String get aboutPolicySectionsSummaryBody =>
      'Записи об автомобилях, топливе, расходах, доходах, обслуживании, показаниях, маршрутах, напоминаниях, проверках, фотографии и документы хранятся локально. Сервера для этих записей нет. В приложении Android может отображаться реклама Google AdMob, которая использует интернет и отдельно обрабатывает рекламные данные.';

  @override
  String get aboutPolicySectionsSummaryTitle => 'Кратко';

  @override
  String get aboutPolicySectionsWhereBody =>
      'Записи хранятся в локальной базе данных SQLite с именем vehico.db внутри приватного хранилища приложения. Выбранный язык и настройки приложения хранятся в локальном хранилище «ключ — значение» устройства (AsyncStorage на мобильных устройствах, local storage браузера в веб-версии). Фотографии автомобилей и экспортированные резервные копии записываются в приватную папку документов приложения; в веб-версии резервные копии хранятся в IndexedDB браузера. Поскольку хранилище локальное, открытие веб-версии в другом браузере или профиле начинается с пустого приложения.';

  @override
  String get aboutPolicySectionsWhereTitle => 'Где хранятся ваши данные';

  @override
  String get aboutPolicyTitle => 'Политика конфиденциальности';

  @override
  String get aboutRowsPrivacyPolicy => 'Политика конфиденциальности';

  @override
  String get aboutRowsPrivacyPolicyHint =>
      'Прочитайте, что хранится, где и что никогда не собирается';

  @override
  String get aboutSectionsPrivacy => 'Ваша приватность';

  @override
  String get aboutTagline =>
      'Учитывайте топливо, расходы и обслуживание ваших автомобилей.';

  @override
  String get aboutTitle => 'О myMovo';

  @override
  String get authAccount => 'Аккаунт';

  @override
  String get authContinueAsGuest => 'Продолжить как гость';

  @override
  String get authEmail => 'Эл. почта';

  @override
  String get authForgotPassword => 'Забыли пароль?';

  @override
  String get authLogin => 'Войти';

  @override
  String get authLogout => 'Выйти';

  @override
  String get authPassword => 'Пароль';

  @override
  String get authProfile => 'Профиль';

  @override
  String get authSignIn => 'Войти';

  @override
  String get authSignUp => 'Регистрация';

  @override
  String get authWelcome => 'Добро пожаловать';

  @override
  String get backupErrorsCorruptFile =>
      'Этот файл повреждён или не является резервной копией myMovo.';

  @override
  String get backupErrorsDecryptFailed =>
      'Неверный пароль, или файл был изменён после создания.';

  @override
  String get backupErrorsDeleteFailed =>
      'Не удалось удалить файл. Повторите попытку.';

  @override
  String get backupErrorsEmptyPassword =>
      'Введите пароль, чтобы зашифровать копию.';

  @override
  String get backupErrorsFileMissing => 'Этого файла больше нет.';

  @override
  String get backupErrorsInvalidSchema =>
      'Эта копия не содержит читаемых данных.';

  @override
  String get backupErrorsPasswordRequired =>
      'Эта резервная копия защищена паролем. Введите пароль, чтобы восстановить её.';

  @override
  String get backupErrorsRestoreFailed =>
      'Восстановление не удалось и было отменено. Ничего не изменилось.';

  @override
  String get backupErrorsShareUnavailable =>
      'Отправка недоступна на этом устройстве. Копия находится в папке резервных копий приложения.';

  @override
  String get backupErrorsUnknown => 'Что-то пошло не так.';

  @override
  String get backupErrorsUnsupportedVersion =>
      'Эта копия из более новой версии myMovo. Обновите приложение перед восстановлением.';

  @override
  String get backupErrorsValidationFailed =>
      'Эта копия не прошла проверку безопасности, поэтому ничего не изменилось.';

  @override
  String get backupErrorsWeakIterations =>
      'Эта копия использует более старый и слабый метод пароля, поэтому эта версия приложения не может её открыть.';

  @override
  String get backupExportAction => 'Создать копию';

  @override
  String get backupExportEncrypted => 'Зашифрованная';

  @override
  String get backupExportEncryptedHint =>
      'AES-256 с паролем. Этот пароль понадобится для восстановления файла.';

  @override
  String get backupExportPlain => 'Без шифрования';

  @override
  String get backupExportPlainHint =>
      'Любой, у кого есть этот файл, сможет прочитать его содержимое. Храните его в надёжном месте.';

  @override
  String get backupExportShareTitle => 'Поделиться копией';

  @override
  String get backupExportTitle => 'Экспорт';

  @override
  String get backupImportAction => 'Выбрать файл';

  @override
  String backupImportAppVersion(Object version) {
    return 'Приложение $version';
  }

  @override
  String backupImportChooseMode(Object name) {
    return 'Выберите способ восстановления $name.';
  }

  @override
  String get backupImportConfirm => 'Восстановить этот файл';

  @override
  String get backupImportConfirmMode => 'Подтвердите способ восстановления';

  @override
  String get backupImportContinue => 'Продолжить';

  @override
  String get backupImportDiscard => 'Выбрать другой файл';

  @override
  String get backupImportEncryptedHint =>
      'Эта резервная копия защищена паролем. Введите пароль, чтобы восстановить её.';

  @override
  String get backupImportFinalConfirm => 'Окончательное подтверждение';

  @override
  String get backupImportMerge => 'Объединить';

  @override
  String get backupImportMergeConfirm =>
      'Объединение добавит недостающие записи и сохранит текущие данные. Сначала создаётся страховочная копия.';

  @override
  String get backupImportMergeHint =>
      'Сохранить текущие данные и добавить недостающие.';

  @override
  String get backupImportReplace => 'Заменить';

  @override
  String get backupImportReplaceConfirm =>
      'Замена удалит текущие данные приложения и восстановит этот файл. Сначала создаётся страховочная копия.';

  @override
  String get backupImportReplaceHint =>
      'Удалить всё здесь и использовать данные из файла.';

  @override
  String get backupImportReplaceWarning =>
      'Замена удаляет все текущие данные. Перед этим создаётся резервная копия.';

  @override
  String get backupImportTitle => 'Восстановление';

  @override
  String get backupPasswordImportLabel =>
      'Пароль резервной копии, если файл зашифрован';

  @override
  String get backupPasswordImportPlaceholder =>
      'Пароль (оставьте пустым, если файл не зашифрован)';

  @override
  String get backupPasswordLabel => 'Пароль резервной копии';

  @override
  String get backupPasswordPlaceholder => 'Введите пароль';

  @override
  String get backupPasswordTitle => 'Требуется пароль';

  @override
  String backupSavedDeleteFile(Object name) {
    return 'Удалить $name';
  }

  @override
  String backupSavedDeleteMessage(Object name) {
    return 'Удалить $name с этого устройства? Текущие данные приложения не изменятся.';
  }

  @override
  String get backupSavedDeleteTitle => 'Удалить файл копии?';

  @override
  String backupSavedRestoreFile(Object name) {
    return 'Восстановить $name';
  }

  @override
  String get backupSavedTitle => 'Копии на этом устройстве';

  @override
  String backupStatusExported(Object size) {
    return 'Копия создана ($size).';
  }

  @override
  String backupStatusExportedSaved(Object size, Object name) {
    return 'Копия создана ($size) и сохранена как $name.';
  }

  @override
  String get backupStatusExporting => 'Создание копии…';

  @override
  String backupStatusImported(Object inserted, Object skipped) {
    return 'Восстановление завершено: добавлено $inserted, уже было $skipped.';
  }

  @override
  String get backupStatusImporting =>
      'Восстановление… это может занять некоторое время.';

  @override
  String get backupStatusInspecting => 'Чтение резервной копии…';

  @override
  String backupStatusMoreWarnings(int count) {
    return '…и ещё $count примечаний.';
  }

  @override
  String get backupStatusPasswordRequired =>
      'Эта резервная копия защищена паролем. Введите пароль и нажмите «Восстановить».';

  @override
  String get backupStatusRestartRequired =>
      'Данные восстановлены. Закройте и откройте приложение для обновления настроек.';

  @override
  String get backupSubtitle =>
      'Сохраните всё в один файл, который можно перенести на другое устройство. Зашифрованные копии защищены вашим паролем.';

  @override
  String get backupTitle => 'Резервная копия и восстановление';

  @override
  String get commonAdd => 'Добавить';

  @override
  String get commonAddLog => 'Добавить запись';

  @override
  String get commonAddRecordChecklist => 'Чек-лист';

  @override
  String get commonAddRecordCloseMenu => 'Закрыть меню';

  @override
  String commonAddRecordComingSoon(Object label) {
    return '$label, скоро';
  }

  @override
  String get commonAddRecordDismiss => 'Dismiss';

  @override
  String get commonAddRecordExpense => 'Расход';

  @override
  String get commonAddRecordFuel => 'Топливо';

  @override
  String get commonAddRecordIncome => 'Доход';

  @override
  String get commonAddRecordLocalNote => 'Stored locally on your device';

  @override
  String get commonAddRecordMenuChecklistCategory => 'Safety';

  @override
  String get commonAddRecordMenuChecklistDescription =>
      'Pre-trip safety & vehicle inspection';

  @override
  String get commonAddRecordMenuChecklistLabel => 'Checklist Run';

  @override
  String get commonAddRecordMenuExpenseCategory => 'Cost';

  @override
  String get commonAddRecordMenuExpenseDescription =>
      'Tolls, parking, fees & supplies';

  @override
  String get commonAddRecordMenuExpenseLabel => 'Expense Log';

  @override
  String get commonAddRecordMenuFuelCategory => 'Energy';

  @override
  String get commonAddRecordMenuFuelDescription =>
      'Refuel or EV charging session';

  @override
  String get commonAddRecordMenuFuelLabel => 'Fuel / Charging';

  @override
  String get commonAddRecordMenuIncomeCategory => 'Revenue';

  @override
  String get commonAddRecordMenuIncomeDescription =>
      'Trip payout, contract or earnings';

  @override
  String get commonAddRecordMenuIncomeLabel => 'Income Record';

  @override
  String get commonAddRecordMenuReadingCategory => 'Mileage';

  @override
  String get commonAddRecordMenuReadingDescription =>
      'Explicit mileage/hour meter';

  @override
  String get commonAddRecordMenuReadingLabel => 'Meter Reading';

  @override
  String get commonAddRecordMenuReminderCategory => 'Alert';

  @override
  String get commonAddRecordMenuReminderDescription =>
      'Time or odometer triggered alert';

  @override
  String get commonAddRecordMenuReminderLabel => 'Reminder';

  @override
  String get commonAddRecordMenuRouteCategory => 'Dispatch';

  @override
  String get commonAddRecordMenuRouteDescription =>
      'Passenger trip or cargo freight';

  @override
  String get commonAddRecordMenuRouteLabel => 'Route / Trip';

  @override
  String get commonAddRecordMenuServiceCategory => 'Repair';

  @override
  String get commonAddRecordMenuServiceDescription =>
      'Preventive & corrective repair';

  @override
  String get commonAddRecordMenuServiceLabel => 'Service / Maintenance';

  @override
  String get commonAddRecordMenuTitle => 'Add Operational Record';

  @override
  String get commonAddRecordReading => 'Показание';

  @override
  String get commonAddRecordReminder => 'Напоминание';

  @override
  String get commonAddRecordRoute => 'Маршрут';

  @override
  String get commonAddRecordService => 'Сервис';

  @override
  String get commonAddRecordSoon => 'Скоро';

  @override
  String get commonAddRecordSubtitle => 'Выберите, что записать';

  @override
  String get commonAddRecordTitle => 'Добавить запись';

  @override
  String get commonAppName => 'myMovo';

  @override
  String get commonAppSlogan => 'ЕЗДИ УМНЕЕ. УПРАВЛЯЙ ПРОЩЕ.';

  @override
  String get commonAttachmentsAdd => 'Добавить вложение';

  @override
  String get commonAttachmentsCancel => 'Отмена';

  @override
  String get commonAttachmentsChooseFromLibrary => 'Выбрать из галереи';

  @override
  String get commonAttachmentsDownload => 'Скачать';

  @override
  String get commonAttachmentsDownloaded => 'Вложение сохранено.';

  @override
  String get commonAttachmentsExportFailed =>
      'Не удалось открыть вложение. Проверьте доступность файла.';

  @override
  String get commonAttachmentsNone => 'Вложения';

  @override
  String get commonAttachmentsPreview => 'Просмотреть вложение';

  @override
  String get commonAttachmentsRemove => 'Удалить вложение';

  @override
  String get commonAttachmentsSaveWithFiles =>
      'Выберите «Сохранить в Файлы», чтобы сохранить копию.';

  @override
  String get commonAttachmentsShare => 'Поделиться';

  @override
  String get commonAttachmentsShareUnavailable =>
      'Отправка файлов недоступна. Используйте скачивание.';

  @override
  String get commonAttachmentsShared => 'Открыты варианты отправки.';

  @override
  String get commonAttachmentsTakePhoto => 'Сделать фото';

  @override
  String commonAttachmentsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Вложения ($count)',
      many: 'Вложений ($count)',
      few: 'Вложения ($count)',
      one: 'Вложение ($count)',
    );
    return '$_temp0';
  }

  @override
  String get commonAttachmentsUnavailable => 'Предпросмотр недоступен';

  @override
  String get commonBack => 'Назад';

  @override
  String get commonCancel => 'Отмена';

  @override
  String get commonClear => 'Очистить';

  @override
  String get commonClearSelection => 'Снять выбор';

  @override
  String get commonClose => 'Закрыть';

  @override
  String get commonDatabaseBusy =>
      'Другая вкладка или окно уже открыли базу данных. Закройте её и перезагрузите страницу.';

  @override
  String get commonDatabaseError =>
      'Не удалось открыть локальную базу данных. Перезагрузите страницу, чтобы повторить попытку.';

  @override
  String get commonDatabaseNativeError =>
      'Не удалось открыть локальную базу данных. Закройте приложение полностью и откройте его снова.';

  @override
  String get commonDatabaseReload => 'Перезагрузить';

  @override
  String get commonDatabaseTitle => 'База данных недоступна';

  @override
  String get commonDateTimeDate => 'Дата';

  @override
  String get commonDateTimeDone => 'Готово';

  @override
  String get commonDateTimeDueDate => 'Срок';

  @override
  String get commonDateTimeEndDate => 'Дата окончания';

  @override
  String get commonDateTimeEndTime => 'Время окончания';

  @override
  String get commonDateTimeHours => 'Часы';

  @override
  String get commonDateTimeMinutes => 'Минуты';

  @override
  String get commonDateTimeNext => 'Далее';

  @override
  String get commonDateTimeNow => 'Сейчас';

  @override
  String get commonDateTimePickTime => 'Выберите время';

  @override
  String get commonDateTimePrev => 'Назад';

  @override
  String get commonDateTimeSelectDate => 'Выбрать дату';

  @override
  String get commonDateTimeSelectTime => 'Выбрать время';

  @override
  String get commonDateTimeStartDate => 'Дата начала';

  @override
  String get commonDateTimeStartTime => 'Время начала';

  @override
  String get commonDateTimeTime => 'Время';

  @override
  String commonDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дней',
      many: '$count дней',
      few: '$count дня',
      one: '$count день',
    );
    return '$_temp0';
  }

  @override
  String get commonDelete => 'Удалить';

  @override
  String get commonDialogCancel => 'Отмена';

  @override
  String get commonDialogComingSoonMessage => 'Пока недоступно.';

  @override
  String commonDialogComingSoonTitle(Object label) {
    return '$label';
  }

  @override
  String get commonDialogDelete => 'Удалить';

  @override
  String commonDialogDeleteChecklistMessage(Object name) {
    return 'Удалить «$name» и его пункты? Сохранённые прохождения сохранят свою копию.';
  }

  @override
  String get commonDialogDeleteChecklistTitle => 'Удалить чек-лист';

  @override
  String commonDialogDeleteEntryMessage(Object name, Object list) {
    return 'Удалить «$name» из списка $list? Существующие записи сохранят значение.';
  }

  @override
  String get commonDialogDeleteEntryTitle => 'Удалить';

  @override
  String commonDialogDeleteRecordMessage(Object type) {
    return 'Удалить $type? Это действие нельзя отменить.';
  }

  @override
  String get commonDialogDeleteRecordTitle => 'Удалить запись';

  @override
  String commonDialogDeleteReminderMessage(Object title) {
    return 'Удалить «$title»? Это действие нельзя отменить.';
  }

  @override
  String get commonDialogDeleteReminderTitle => 'Удалить напоминание';

  @override
  String get commonDialogNotAvailable => 'Пока недоступно.';

  @override
  String get commonDialogPermissionRequired => 'Требуется разрешение';

  @override
  String get commonDialogRemove => 'Удалить';

  @override
  String get commonDone => 'Готово';

  @override
  String get commonEdit => 'Изменить';

  @override
  String get commonEmptyNoActivityDescription =>
      'Запишите первую заправку, чтобы увидеть её здесь.';

  @override
  String get commonEmptyNoActivityTitle => 'Пока нет активности';

  @override
  String commonExpenseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count расходов',
      many: '$count расходов',
      few: '$count расхода',
      one: '$count расход',
    );
    return '$_temp0';
  }

  @override
  String get commonListSelectAddNew => 'Добавить новое…';

  @override
  String commonListSelectAddNewFor(Object label) {
    return 'Добавить: $label';
  }

  @override
  String get commonListSelectAddNewType => 'Добавить новый тип…';

  @override
  String get commonListSelectClearSelection => 'Снять выбор';

  @override
  String commonListSelectDecrease(Object label) {
    return 'Уменьшить: $label';
  }

  @override
  String get commonListSelectDone => 'Готово';

  @override
  String get commonListSelectDuplicateWarning =>
      'Уже существует — выбирается существующее';

  @override
  String get commonListSelectExistingHint =>
      'Уже есть — нажмите Enter или ✓ для выбора.';

  @override
  String commonListSelectIncrease(Object label) {
    return 'Увеличить: $label';
  }

  @override
  String get commonListSelectNoMatches => 'Нет совпадений';

  @override
  String get commonListSelectSaveFailed =>
      'Не удалось сохранить. Попробуйте ещё раз.';

  @override
  String get commonListSelectSearchOrAdd => 'Найти или добавить…';

  @override
  String commonListSelectSearchOrAddFor(Object label) {
    return 'Найти или добавить: $label';
  }

  @override
  String get commonListSelectSearchOrAddHint =>
      'Введите текст для поиска. Enter или + добавит новый пункт.';

  @override
  String get commonListSelectSearchPlaceholder => 'Поиск…';

  @override
  String get commonListSelectSelect => 'Выбрать';

  @override
  String commonListSelectSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count выбрано',
      many: '$count выбрано',
      few: '$count выбрано',
      one: '$count выбран',
    );
    return '$_temp0';
  }

  @override
  String get commonListSelectTapToSelect =>
      'Нажмите, чтобы выбрать один или несколько';

  @override
  String commonListSelectUseExisting(Object name) {
    return 'Выбрать существующий $name';
  }

  @override
  String get commonListSeparator => ', ';

  @override
  String get commonLoadFailed =>
      'Не удалось загрузить данные. Попробуйте ещё раз.';

  @override
  String get commonLoading => 'Загрузка…';

  @override
  String get commonLogValidationChecking => 'Проверка истории автомобиля…';

  @override
  String get commonLogValidationDescription =>
      'Проверьте отмеченные значения. Необычные значения можно подтвердить. Некорректные числа необходимо исправить.';

  @override
  String get commonLogValidationFieldsAmount => 'Общая сумма';

  @override
  String get commonLogValidationFieldsCapacity => 'Ёмкость батареи';

  @override
  String get commonLogValidationFieldsDate => 'Дата';

  @override
  String get commonLogValidationFieldsDistance => 'Расстояние поездки';

  @override
  String get commonLogValidationFieldsDriverPay => 'Оплата водителю';

  @override
  String get commonLogValidationFieldsFreightValue => 'Стоимость груза';

  @override
  String get commonLogValidationFieldsIncome => 'Доход поездки';

  @override
  String get commonLogValidationFieldsInterval => 'Интервал повтора';

  @override
  String get commonLogValidationFieldsOdometer => 'Показание счётчика';

  @override
  String get commonLogValidationFieldsQuantity =>
      'Количество топлива / энергии';

  @override
  String get commonLogValidationFieldsRecord => 'Запись';

  @override
  String get commonLogValidationFieldsRepeatCount => 'Количество повторов';

  @override
  String get commonLogValidationFieldsStartOdometer => 'Начальное показание';

  @override
  String get commonLogValidationFieldsUnitPrice => 'Цена за единицу';

  @override
  String get commonLogValidationFieldsVolume => 'Объём груза';

  @override
  String get commonLogValidationFieldsWeight => 'Вес груза';

  @override
  String get commonLogValidationFixTitle => 'Исправьте запись';

  @override
  String commonLogValidationIssuesCapacity(Object value, Object capacity) {
    return 'Энергия: $value кВт·ч, выше указанной ёмкости $capacity кВт·ч.';
  }

  @override
  String get commonLogValidationIssuesCheckFailed =>
      'Не удалось проверить историю. Проверьте запись и повторите сохранение.';

  @override
  String get commonLogValidationIssuesDuplicate =>
      'Уже есть похожая запись для этого автомобиля, типа, даты, суммы и показания. Проверьте дубликат.';

  @override
  String get commonLogValidationIssuesEndBeforeStart =>
      'Конечное показание должно превышать начальное.';

  @override
  String get commonLogValidationIssuesFutureDate =>
      'Дата записи находится в будущем.';

  @override
  String get commonLogValidationIssuesInvalidNumber =>
      'Введите конечное неотрицательное число. Количество, цена за единицу и ёмкость должны быть больше нуля.';

  @override
  String commonLogValidationIssuesLargeMileage(Object limit) {
    return 'Счётчик увеличился более чем на $limit единиц в день. Проверьте цифры и дату.';
  }

  @override
  String get commonLogValidationIssuesOdometerOrder =>
      'Показание противоречит предыдущей или следующей записи. Проверьте дату и счётчик.';

  @override
  String commonLogValidationIssuesTripSpeed(Object limit) {
    return 'Расстояние и время предполагают скорость выше $limit единиц расстояния в час. Проверьте показания и время.';
  }

  @override
  String commonLogValidationIssuesUnusualValue(
    Object value,
    Object usual,
    int count,
  ) {
    return 'Введено: $value. Обычная медиана: $usual по $count сопоставимым записям. Значение выходит за диапазон от половины до удвоенной медианы.';
  }

  @override
  String get commonLogValidationIssuesZeroCost =>
      'Общая стоимость — <bold>НОЛЬ</bold>. Сохраните или отмените, чтобы указать стоимость.';

  @override
  String get commonLogValidationReview => 'Проверить запись';

  @override
  String get commonLogValidationSaveAnyway => 'Всё равно сохранить';

  @override
  String get commonLogValidationTitle => 'Проверка перед сохранением';

  @override
  String get commonMeterHourMeter => 'Счётчик моточасов';

  @override
  String commonMeterHoursSinceLast(Object value) {
    return '$value с прошлого замера';
  }

  @override
  String commonMeterLabelWithUnit(Object unit) {
    return 'Одометр ($unit)';
  }

  @override
  String commonMeterLabelWithUnitHours(Object unit) {
    return 'Счётчик моточасов ($unit)';
  }

  @override
  String get commonMeterLogHours => 'Записать моточасы';

  @override
  String get commonMeterOdometer => 'Одометр';

  @override
  String get commonNext => 'Далее';

  @override
  String get commonNow => 'Сейчас';

  @override
  String get commonOnboardingFeaturesChecklistsDescription =>
      'Чек-листы перед поездкой и после поездки, которые можно запустить в любое время.';

  @override
  String get commonOnboardingFeaturesChecklistsTitle => 'Чек-листы';

  @override
  String get commonOnboardingFeaturesExpensesDescription =>
      'Записывайте ремонт, страховку, парковку и другие расходы на транспорт.';

  @override
  String get commonOnboardingFeaturesExpensesTitle => 'Расходы';

  @override
  String get commonOnboardingFeaturesFinish =>
      'Завершить и добавить транспортное средство';

  @override
  String get commonOnboardingFeaturesFleetDescription =>
      'Отслеживайте весь автопарк из одного места.';

  @override
  String get commonOnboardingFeaturesFleetTitle =>
      'Несколько транспортных средств';

  @override
  String get commonOnboardingFeaturesFuelDescription =>
      'Записывайте заправки, расход и одометр, чтобы отслеживать расход топлива со временем.';

  @override
  String get commonOnboardingFeaturesFuelTitle => 'Журналы топлива';

  @override
  String get commonOnboardingFeaturesMaintenanceDescription =>
      'Настраивайте графики обслуживания и получайте напоминания заранее.';

  @override
  String get commonOnboardingFeaturesMaintenanceTitle =>
      'Техническое обслуживание';

  @override
  String commonOnboardingFeaturesProgress(Object step, Object total) {
    return 'Шаг $step из $total';
  }

  @override
  String get commonOnboardingFeaturesReportsDescription =>
      'Тенденции расходов, эффективности и использования для каждого транспортного средства.';

  @override
  String get commonOnboardingFeaturesReportsTitle => 'Отчёты';

  @override
  String get commonOnboardingFeaturesSkip => 'Пропустить обзор';

  @override
  String get commonOnboardingFeaturesSkipHint =>
      'Пропустить обзор функций и сразу перейти к добавлению транспортного средства.';

  @override
  String get commonOnboardingLanguageContinue => 'Продолжить';

  @override
  String get commonOnboardingLanguageSkip => 'Пропустить настройку';

  @override
  String get commonOnboardingLanguageSkipHint =>
      'Сразу перейти в приложение. Транспортное средство можно добавить позже.';

  @override
  String get commonOnboardingLanguageSubtitle =>
      'Приложение и направление макета следуют вашему выбору.';

  @override
  String get commonOnboardingLanguageTitle => 'Выберите язык';

  @override
  String get commonOnboardingVehicleCreate => 'Сохранить и продолжить';

  @override
  String commonOnboardingVehicleOdometer(Object unit) {
    return 'Одометр ($unit)';
  }

  @override
  String get commonOnboardingVehicleSkip =>
      'Пропустить — добавить первое транспортное средство позже';

  @override
  String get commonOnboardingVehicleSkipHint =>
      'Продолжить без транспортного средства. Добавить его можно позже в гараже.';

  @override
  String get commonOnboardingVehicleSubtitle =>
      'Начните с добавления транспортного средства, которое хотите отслеживать.';

  @override
  String get commonOnboardingVehicleTitle =>
      'Добавьте свое первое транспортное средство';

  @override
  String get commonOnboardingWelcomeAddAnotherCar =>
      'Добавить ещё одно транспортное средство';

  @override
  String get commonOnboardingWelcomeContinue => 'Продолжить';

  @override
  String get commonOnboardingWelcomeFinishAndEnterApp =>
      'Завершить и войти в приложение';

  @override
  String get commonOnboardingWelcomeIntro =>
      'Отслеживайте транспортные средства, топливо, расходы и другое — всё остаётся приватным на вашем устройстве.';

  @override
  String get commonOnboardingWelcomeNoUploads =>
      'Записи об автомобилях остаются на этом устройстве. Реклама в Android отдельно использует сервисы Google; записи не передаются в AdMob.';

  @override
  String get commonOnboardingWelcomePrivacyBody =>
      'Все ваши данные остаются на вашем устройстве. Мы никогда не загружаем записи о транспортных средствах, журналы топлива или фотографии на какие-либо серверы. Ничто не покидает ваш телефон без вашего явного разрешения.';

  @override
  String commonOnboardingWelcomeReturningBody(int count) {
    return 'У вас уже $count транспортное(е) средство(а). Добавьте ещё одно, или завершите и войдите в приложение.';
  }

  @override
  String get commonOnboardingWelcomeTitle => 'Добро пожаловать в myMovo';

  @override
  String get commonPermissionsCameraAccess =>
      'Приложению myMovo нужен доступ к камере, чтобы фотографировать ваш автомобиль.';

  @override
  String get commonPermissionsCouldNotAddPhoto => 'Не удалось добавить фото';

  @override
  String get commonPermissionsPhotoAccess =>
      'Приложению myMovo нужен доступ к фото, чтобы добавлять их к автомобилям.';

  @override
  String get commonPermissionsRequired => 'Требуется разрешение';

  @override
  String get commonPermissionsTryAnother =>
      'Возникла проблема при добавлении фото. Попробуйте другое.';

  @override
  String commonRecordCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count записей',
      many: '$count записей',
      few: '$count записи',
      one: '$count запись',
    );
    return '$_temp0';
  }

  @override
  String get commonRemove => 'Удалить';

  @override
  String get commonRetry => 'Повторить';

  @override
  String get commonSave => 'Сохранить';

  @override
  String get commonSaveChanges => 'Сохранить изменения';

  @override
  String get commonSaveLog => 'Сохранить запись';

  @override
  String get commonSaving => 'Сохранение…';

  @override
  String get commonSearchClearSearch => 'Очистить поиск';

  @override
  String get commonSearchCloseSearch => 'Закрыть поиск';

  @override
  String get commonSearchNoMatches => 'Ничего не найдено';

  @override
  String get commonSearchPlaceholder => 'Поиск по записям…';

  @override
  String get commonSearchSearchRecords => 'Поиск по записям';

  @override
  String commonSearchShowingOf(Object shown, Object total) {
    return 'Показано $shown из $total записей';
  }

  @override
  String get commonSearchTryDifferent => 'Попробуйте другой запрос…';

  @override
  String get commonSoon => 'Скоро';

  @override
  String get commonStatusAboveTarget => 'Выше цели';

  @override
  String get commonStatusBelowTarget => 'Ниже цели';

  @override
  String get commonStatusOnTarget => 'В пределах цели';

  @override
  String get commonTabsGarage => 'myMovo';

  @override
  String get commonTabsLogs => 'Журналы';

  @override
  String get commonTabsMaintenance => 'Обслуживание';

  @override
  String get commonTabsMore => 'Ещё';

  @override
  String get commonTabsReminders => 'Напоминания';

  @override
  String get commonTabsReports => 'Отчёты';

  @override
  String get commonTabsSettings => 'Настройки';

  @override
  String get commonTimeRangeAllTime => 'Всё время';

  @override
  String get commonTimeRangeCurrentMonth => 'Текущий месяц';

  @override
  String get commonTimeRangeCurrentYear => 'Текущий год';

  @override
  String get commonTimeRangeCustomRange => 'Свой период';

  @override
  String get commonTimeRangeDone => 'Готово';

  @override
  String get commonTimeRangeEndDate => 'Дата окончания';

  @override
  String get commonTimeRangeLabel => 'Период';

  @override
  String get commonTimeRangeLast3Months => 'Последние 3 месяца';

  @override
  String get commonTimeRangeLast6Months => 'Последние 6 месяцев';

  @override
  String get commonTimeRangeLastYear => 'Прошлый год';

  @override
  String get commonTimeRangePreviousMonth => 'Прошлый месяц';

  @override
  String get commonTimeRangeStartDate => 'Дата начала';

  @override
  String get commonTimeRangeThisWeek => 'Эта неделя';

  @override
  String get commonTimeRangeToday => 'Сегодня';

  @override
  String commonTypeNameOthers(int count, Object name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$name + $count других',
      many: '$name + $count других',
      few: '$name + $count других',
      one: '$name + $count другой',
    );
    return '$_temp0';
  }

  @override
  String get commonUnitsGallonImperial => 'брит. гал.';

  @override
  String get commonUnitsGallonUs => 'гал. США';

  @override
  String get commonUnitsGge => 'GGE';

  @override
  String get commonUnitsHrs => 'ч';

  @override
  String get commonUnitsKg => 'кг';

  @override
  String get commonUnitsKm => 'км';

  @override
  String get commonUnitsLiter => 'л';

  @override
  String get commonUnitsM3 => 'м³';

  @override
  String get commonUnitsMi => 'миль';

  @override
  String get commonValidationCostGreaterThanZero => 'Введите сумму больше 0.';

  @override
  String get commonValidationCostsMustBeNumbers =>
      'Суммы должны быть корректными числами.';

  @override
  String get commonValidationDiscountTooHigh =>
      'Скидка не может превышать итог.';

  @override
  String get commonValidationEndBeforeStart =>
      'Конец не должен быть раньше начала.';

  @override
  String get commonValidationEndOdometerGreater =>
      'Конечный пробег должен быть больше начального.';

  @override
  String get commonValidationInvalidDate => 'Используйте формат ГГГГ-ММ-ДД.';

  @override
  String get commonValidationInvalidDiscount => 'Введите корректную скидку.';

  @override
  String get commonValidationInvalidNumber => 'Введите корректное число.';

  @override
  String get commonValidationInvalidOdometer =>
      'Введите корректное показание одометра.';

  @override
  String get commonValidationInvalidTime => 'Используйте формат ЧЧ:ММ.';

  @override
  String get commonValidationInvalidYear =>
      'Введите корректный год (например, 2020).';

  @override
  String get commonValidationItemPriceRequired =>
      'Укажите цену каждого пункта. Введите 0, если он бесплатный.';

  @override
  String get commonValidationRequired => 'Это поле обязательно.';

  @override
  String commonValidationSelectAtLeastOne(Object type) {
    return 'Выберите хотя бы один вариант: $type.';
  }

  @override
  String commonVehicleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count автомобилей',
      many: '$count автомобилей',
      few: '$count автомобиля',
      one: '$count автомобиль',
    );
    return '$_temp0';
  }

  @override
  String get commonView => 'Просмотр';

  @override
  String get insuranceFormAddPolicy => 'Добавить полис';

  @override
  String get insuranceFormAddVehicle => 'Добавить автомобиль';

  @override
  String get insuranceFormClearEndDate => 'Очистить дату окончания';

  @override
  String get insuranceFormCoverageAmount => 'Сумма покрытия';

  @override
  String get insuranceFormDeductible => 'Франшиза';

  @override
  String get insuranceFormEdit => 'Изменить полис';

  @override
  String get insuranceFormEndDate => 'Дата окончания';

  @override
  String get insuranceFormEndDateOptional =>
      'Необязательно — оставьте пустым для бессрочного полиса';

  @override
  String get insuranceFormNew => 'Новый полис';

  @override
  String get insuranceFormNotes => 'Заметки';

  @override
  String get insuranceFormNotesPlaceholder => 'Дополнительные заметки…';

  @override
  String get insuranceFormPolicyNumber => 'Номер полиса';

  @override
  String get insuranceFormPolicyNumberPlaceholder => 'например, POL-12345';

  @override
  String get insuranceFormPolicyType => 'Тип полиса';

  @override
  String get insuranceFormPremium => 'Премия';

  @override
  String get insuranceFormPremiumPlaceholder => 'например, 450.00';

  @override
  String get insuranceFormProvider => 'Страховая';

  @override
  String get insuranceFormProviderPlaceholder => 'например, Allianz';

  @override
  String get insuranceFormSaveChanges => 'Сохранить изменения';

  @override
  String get insuranceFormSaving => 'Сохранение…';

  @override
  String get insuranceFormStartDate => 'Дата начала';

  @override
  String get insuranceFormStatus => 'Статус';

  @override
  String get insuranceFormVehicle => 'Автомобиль';

  @override
  String get insuranceListActivePolicies => 'Активные полисы';

  @override
  String get insuranceListAllVehicles => 'Все автомобили';

  @override
  String get insuranceListAnnualPremium => 'Годовая премия';

  @override
  String insuranceListCancelMessage(Object provider) {
    return 'Расторгнуть полис «$provider»? Полис останется в списке как расторгнутый.';
  }

  @override
  String get insuranceListCancelPolicy => 'Расторгнуть полис';

  @override
  String get insuranceListCancelTitle => 'Расторгнуть полис';

  @override
  String get insuranceListCheapestPremium => 'Мин. премия';

  @override
  String insuranceListDaysAgo(Object days) {
    return '$days дн. назад';
  }

  @override
  String insuranceListDaysLeft(Object days) {
    return 'осталось $days дн.';
  }

  @override
  String insuranceListDeleteMessage(Object provider) {
    return 'Удалить полис «$provider»? Это действие нельзя отменить.';
  }

  @override
  String get insuranceListDeleteTitle => 'Удалить полис';

  @override
  String get insuranceListEmptyHint =>
      'Нажмите +, чтобы добавить первый полис.';

  @override
  String get insuranceListEmptyTitle => 'Полисов пока нет';

  @override
  String get insuranceListEntryHint => 'Полисы и продления';

  @override
  String get insuranceListExpiringSoon => 'Скоро истекают';

  @override
  String get insuranceListNoVehiclesHint =>
      'Добавьте автомобиль в гараже, чтобы видеть его полисы.';

  @override
  String get insuranceListNoVehiclesTitle => 'Пока нет автомобилей';

  @override
  String get insuranceListOpenEnded => 'Без срока';

  @override
  String get insuranceStatusActive => 'Активен';

  @override
  String get insuranceStatusCancelled => 'Расторгнут';

  @override
  String get insuranceStatusExpired => 'Истёк';

  @override
  String get insuranceStatusExpiringSoon => 'Скоро истекает';

  @override
  String get insuranceStatusPending => 'Ожидает';

  @override
  String get insuranceTitle => 'Страховка';

  @override
  String get insuranceTypeCollision => 'Столкновение';

  @override
  String get insuranceTypeComprehensive => 'Каско';

  @override
  String get insuranceTypeLiability => 'Ответственность';

  @override
  String get insuranceTypeOther => 'Другое';

  @override
  String get insuranceTypeThirdParty => 'ОСАГО';

  @override
  String get maintenanceActivityDestination => 'Назначение';

  @override
  String get maintenanceActivityDistance => 'Расстояние';

  @override
  String get maintenanceActivityDriver => 'Водитель';

  @override
  String get maintenanceActivityDueDate => 'Срок';

  @override
  String get maintenanceActivityEnd => 'Окончание';

  @override
  String get maintenanceActivityOrigin => 'Отправление';

  @override
  String get maintenanceActivityStart => 'Начало';

  @override
  String get maintenanceActivityStatus => 'Статус';

  @override
  String get maintenanceActivityStatusDone => 'Выполнено';

  @override
  String get maintenanceActivityStatusOverdue => 'Просрочено';

  @override
  String get maintenanceActivityStatusPending => 'Открыто';

  @override
  String get maintenanceAddReminder => 'Добавить напоминание';

  @override
  String get maintenanceAddVehicleFirst =>
      'Сначала добавьте автомобиль в гараже.';

  @override
  String get maintenanceAddVehicleHint =>
      'Добавьте автомобиль, чтобы увидеть его записи.';

  @override
  String maintenanceBannerDueSoon(Object title) {
    return '«$title» скоро';
  }

  @override
  String maintenanceBannerNearestAt(Object distance, Object value) {
    return 'В пределах $distance — ближайшее $value';
  }

  @override
  String maintenanceBannerTasksDue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count задач ТО',
      many: '$count задач ТО',
      few: '$count задачи ТО',
      one: '$count задача ТО',
    );
    return '$_temp0';
  }

  @override
  String maintenanceBannerWithinInterval(Object distance) {
    return 'В пределах $distance до ТО';
  }

  @override
  String get maintenanceCardAmount => 'Сумма';

  @override
  String maintenanceCardAmountWithUnit(Object unit) {
    return 'Объём ($unit)';
  }

  @override
  String get maintenanceCardCategory => 'Категория';

  @override
  String get maintenanceCardChargeNote => 'Зарядка';

  @override
  String get maintenanceCardCharging => 'Зарядка';

  @override
  String get maintenanceCardCost => 'Стоимость';

  @override
  String maintenanceCardDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'осталось $count дней',
      many: 'осталось $count дней',
      few: 'осталось $count дня',
      one: 'остался $count день',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceCardEfficiency => 'Расход';

  @override
  String get maintenanceCardElectricCharge => 'Зарядка';

  @override
  String maintenanceCardEveryDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'каждые $count дней',
      many: 'каждые $count дней',
      few: 'каждые $count дня',
      one: 'каждый $count день',
    );
    return '$_temp0';
  }

  @override
  String maintenanceCardEveryKm(Object distance) {
    return 'каждые $distance';
  }

  @override
  String get maintenanceCardFuelNote => 'Заправка';

  @override
  String get maintenanceCardFuelStop => 'Заправка';

  @override
  String get maintenanceCardFullTank => 'Полный бак';

  @override
  String maintenanceCardKmLeft(Object distance) {
    return 'осталось $distance';
  }

  @override
  String get maintenanceCardLitersFilled => 'Залито литров';

  @override
  String maintenanceCardLogReminder(Object title) {
    return 'Записать $title';
  }

  @override
  String get maintenanceCardMarkAsDone => 'Отметить выполненным';

  @override
  String get maintenanceCardNext => 'Далее';

  @override
  String get maintenanceCardNoDescription => 'Без описания';

  @override
  String get maintenanceCardNoNote => 'Без заметки';

  @override
  String get maintenanceCardNote => 'Заметка';

  @override
  String get maintenanceCardOdometer => 'Одометр';

  @override
  String get maintenanceCardOpenForm => 'Записать';

  @override
  String get maintenanceCardPricePerUnit => 'Цена за единицу';

  @override
  String get maintenanceCardTotalCost => 'Итого';

  @override
  String get maintenanceCardType => 'Тип';

  @override
  String get maintenanceChecklistFormChecklist => 'Чек-лист';

  @override
  String maintenanceChecklistFormItems(Object done, Object total) {
    return 'Пункты ($done/$total)';
  }

  @override
  String get maintenanceChecklistFormNew => 'Новый чек-лист';

  @override
  String get maintenanceChecklistFormNotes => 'Заметки';

  @override
  String maintenanceChecklistFormSave(Object done, Object total) {
    return 'Сохранить чек-лист ($done/$total)';
  }

  @override
  String get maintenanceChecklistFormSelectChecklist => 'Выберите чек-лист.';

  @override
  String get maintenanceChecklistFormVehicle => 'Автомобиль';

  @override
  String get maintenanceChecklistsAdd => 'Добавить';

  @override
  String get maintenanceChecklistsAddItem => 'Добавить пункт…';

  @override
  String get maintenanceChecklistsAddTemplate => 'Добавить шаблон';

  @override
  String get maintenanceChecklistsAllDone => 'Всё отмечено';

  @override
  String get maintenanceChecklistsCancel => 'Отмена';

  @override
  String maintenanceChecklistsCompleted(int count) {
    return 'Выполнены ($count)';
  }

  @override
  String get maintenanceChecklistsDelete => 'Удалить';

  @override
  String maintenanceChecklistsDeleteTemplate(Object name) {
    return 'Удалить $name';
  }

  @override
  String maintenanceChecklistsItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count пунктов',
      many: '$count пунктов',
      few: '$count пункта',
      one: '$count пункт',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceChecklistsNewTemplate => 'Название нового шаблона…';

  @override
  String get maintenanceChecklistsNothingPending =>
      'Ничего не ожидает. Нажмите +, чтобы начать чек-лист.';

  @override
  String maintenanceChecklistsPending(int count) {
    return 'Ожидают ($count)';
  }

  @override
  String maintenanceChecklistsRemoveItem(Object label) {
    return 'Убрать $label';
  }

  @override
  String maintenanceChecklistsRunProgress(Object done, Object total) {
    return '$done/$total выполнено';
  }

  @override
  String get maintenanceChecklistsSave => 'Сохранить';

  @override
  String get maintenanceChecklistsTemplates => 'Шаблоны';

  @override
  String get maintenanceChecklistsTitle => 'Чек-листы';

  @override
  String get maintenanceChecklistsVehicle => 'Автомобиль';

  @override
  String get maintenanceCreateVehicleFirst =>
      'Сначала создайте автомобиль в гараже.';

  @override
  String get maintenanceDetailBoardCompletions => 'Выполнено';

  @override
  String get maintenanceDetailBoardDue => 'Срок выполнения';

  @override
  String get maintenanceDetailBoardDueMeter => 'Пробег выполнения';

  @override
  String get maintenanceDetailBoardLastCompleted =>
      'Последнее выполнение / обслуживание';

  @override
  String get maintenanceDetailBoardNoNotes => 'Нет заметок.';

  @override
  String get maintenanceDetailBoardOverview => 'Обзор';

  @override
  String get maintenanceDetailBoardRepeat => 'Настройки повторения';

  @override
  String get maintenanceDriversActive => 'Активный водитель';

  @override
  String get maintenanceDriversAdd => 'Новый водитель';

  @override
  String get maintenanceDriversAssign => 'Назначенный водитель';

  @override
  String get maintenanceDriversAssignPlaceholder => 'Выберите водителя';

  @override
  String maintenanceDriversAssignedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count водителей',
      many: '$count водителей',
      few: '$count водителя',
      one: '$count водитель',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDriversDeleteMessage(Object name) {
    return 'Удалить $name? Записи сохранятся, но без водителя.';
  }

  @override
  String get maintenanceDriversEdit => 'Изменить водителя';

  @override
  String get maintenanceDriversEmail => 'Email';

  @override
  String get maintenanceDriversEmptyHint =>
      'Добавьте водителей, чтобы назначать их на технику, рейсы, расходы и ТО.';

  @override
  String get maintenanceDriversEmptyTitle => 'Водителей пока нет';

  @override
  String get maintenanceDriversExpiryInvalid =>
      'Введите корректную дату окончания.';

  @override
  String maintenanceDriversExpiryLabel(Object date) {
    return 'До $date';
  }

  @override
  String get maintenanceDriversInactive => 'Неактивен';

  @override
  String get maintenanceDriversLicenseClass => 'Категория';

  @override
  String get maintenanceDriversLicenseExpired => 'Права истекли';

  @override
  String get maintenanceDriversLicenseExpiry => 'Действительны до';

  @override
  String get maintenanceDriversLicenseNumber => 'Номер прав';

  @override
  String maintenanceDriversLicenseReminder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Истекает через $count дня',
      many: 'Истекает через $count дней',
      few: 'Истекает через $count дня',
      one: 'Истекает через $count день',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceDriversLicenseSection => 'Права водителей';

  @override
  String get maintenanceDriversLicenseSoon => 'Скоро истекают';

  @override
  String maintenanceDriversLinkedWarning(Object name, int count) {
    return '$name связан с $count записями или назначениями. Записи и имя водителя в заметках сохранятся, связь с водителем будет удалена. Продолжить?';
  }

  @override
  String get maintenanceDriversLinkedWarningTitle =>
      'У водителя есть связанные записи';

  @override
  String get maintenanceDriversName => 'Имя';

  @override
  String get maintenanceDriversNamePlaceholder => 'например, Ahmed Hassan';

  @override
  String get maintenanceDriversNameRequired => 'Укажите имя водителя.';

  @override
  String get maintenanceDriversNoContact => 'Контактов нет';

  @override
  String get maintenanceDriversNotes => 'Заметки';

  @override
  String get maintenanceDriversNotesPlaceholder => 'Дополнительные заметки…';

  @override
  String get maintenanceDriversPhone => 'Телефон';

  @override
  String maintenanceDriversRemoveAssignment(Object name) {
    return 'Убрать $name из этого транспорта';
  }

  @override
  String get maintenanceDriversSubtitle => 'Профили, права и назначения';

  @override
  String get maintenanceDriversTitle => 'Водители';

  @override
  String maintenanceDriversUsageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count записей',
      many: '$count записей',
      few: '$count записи',
      one: '$count запись',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceEmptyExpensesHint =>
      'Нажмите +, чтобы записать первый расход.';

  @override
  String get maintenanceEmptyExpensesTitle => 'Нет расходов';

  @override
  String get maintenanceEmptyFuelHint =>
      'Нажмите +, чтобы записать первую заправку.';

  @override
  String get maintenanceEmptyFuelTitle => 'Нет записей о заправках';

  @override
  String get maintenanceEmptyHistoryHint =>
      'Здесь отображаются заправки, расходы, обслуживание, напоминания, показания, маршруты, проверки и доходы.';

  @override
  String get maintenanceEmptyHistoryTitle => 'Пока нет записей';

  @override
  String get maintenanceEmptyMaintenanceHint =>
      'Нажмите +, чтобы записать первое обслуживание.';

  @override
  String get maintenanceEmptyMaintenanceTitle => 'Нет записей о ТО';

  @override
  String get maintenanceEmptyRemindersHint =>
      'Создайте напоминание по дате или показанию одометра.';

  @override
  String get maintenanceEmptyRemindersTitle => 'Нет активных напоминаний';

  @override
  String get maintenanceExpenseFormAddExpense => 'Добавить расход';

  @override
  String get maintenanceExpenseFormAddType => 'Добавить новый тип…';

  @override
  String get maintenanceExpenseFormCostPerType => 'Сумма по типам';

  @override
  String get maintenanceExpenseFormCostPlaceholder => '0.00';

  @override
  String get maintenanceExpenseFormDate => 'Дата';

  @override
  String get maintenanceExpenseFormDiscount => 'Скидка';

  @override
  String get maintenanceExpenseFormDiscountPlaceholder => 'например, 5.00';

  @override
  String get maintenanceExpenseFormDriver => 'Водитель';

  @override
  String get maintenanceExpenseFormEdit => 'Изменить расход';

  @override
  String maintenanceExpenseFormExpenseType(int count) {
    return 'Тип расхода (выбрано: $count)';
  }

  @override
  String get maintenanceExpenseFormExpenseTypeLabel => 'Тип расхода';

  @override
  String maintenanceExpenseFormLastRecorded(Object value) {
    return 'Последнее: $value';
  }

  @override
  String get maintenanceExpenseFormLocation => 'Место';

  @override
  String get maintenanceExpenseFormNew => 'Новый расход';

  @override
  String get maintenanceExpenseFormNotes => 'Заметки';

  @override
  String get maintenanceExpenseFormNotesPlaceholder =>
      'Дополнительные заметки…';

  @override
  String get maintenanceExpenseFormOdometer => 'Показание одометра';

  @override
  String get maintenanceExpenseFormOdometerPlaceholder => 'например, 45000';

  @override
  String get maintenanceExpenseFormPayment => 'Способ оплаты';

  @override
  String maintenanceExpenseFormRemoveType(Object name) {
    return 'Убрать $name';
  }

  @override
  String get maintenanceExpenseFormSaveChanges => 'Сохранить изменения';

  @override
  String get maintenanceExpenseFormSaving => 'Сохранение…';

  @override
  String get maintenanceExpenseFormSelectDriver => 'Выберите водителя';

  @override
  String get maintenanceExpenseFormSelectExpenseTypes =>
      'Выберите типы расходов';

  @override
  String get maintenanceExpenseFormSelectLocation => 'Выберите место';

  @override
  String get maintenanceExpenseFormSelectPayment => 'Выберите способ оплаты';

  @override
  String get maintenanceExpenseFormSelectType =>
      'Выберите хотя бы один тип расхода.';

  @override
  String get maintenanceExpenseFormTime => 'Время';

  @override
  String get maintenanceExpenseFormTitle => 'Название';

  @override
  String get maintenanceExpenseFormTitlePlaceholder =>
      'например, Ежемесячный визит в сервис';

  @override
  String get maintenanceExpenseFormTotal => 'Итого';

  @override
  String get maintenanceExpenseFormTypesTitle => 'Типы расходов';

  @override
  String get maintenanceExpenseFormVehicle => 'Автомобиль';

  @override
  String get maintenanceExpenseReportReport => 'Отчёт';

  @override
  String maintenanceFleetBreakdown(
    Object fuel,
    Object service,
    Object expense,
  ) {
    return 'топливо $fuel · ТО $service · прочее $expense';
  }

  @override
  String maintenanceFleetCostPerUnit(Object unit) {
    return 'Затраты / $unit';
  }

  @override
  String maintenanceFleetCostPerUnitShort(Object value, Object unit) {
    return '$value / $unit';
  }

  @override
  String get maintenanceFleetDriverRollup => 'Сводка по водителям';

  @override
  String get maintenanceFleetEmptyHint =>
      'Добавьте технику, чтобы видеть доходы, расходы и напоминания по парку.';

  @override
  String get maintenanceFleetEmptyTitle => 'В парке пока нет техники';

  @override
  String get maintenanceFleetFleetIncome => 'Доходы парка';

  @override
  String get maintenanceFleetFleetNet => 'Итог';

  @override
  String get maintenanceFleetFleetSpend => 'Расходы парка';

  @override
  String get maintenanceFleetIncome => 'Доход';

  @override
  String get maintenanceFleetIncomeVsSpend => 'доход минус расходы';

  @override
  String maintenanceFleetLastService(Object date) {
    return 'Последнее ТО $date';
  }

  @override
  String get maintenanceFleetMonthNet => 'Итог за месяц';

  @override
  String get maintenanceFleetMonthlySpend => 'Расходы парка по месяцам';

  @override
  String get maintenanceFleetOpenReminders => 'Открытые напоминания';

  @override
  String get maintenanceFleetPerVehicle => 'По технике';

  @override
  String get maintenanceFleetRangeAll => 'Всё время';

  @override
  String get maintenanceFleetRangeMonth => 'Этот месяц';

  @override
  String get maintenanceFleetRangeQuarter => '3 месяца';

  @override
  String get maintenanceFleetRangeYear => '12 месяцев';

  @override
  String get maintenanceFleetRangesCostAtLimit => 'На пределе';

  @override
  String get maintenanceFleetRangesCostOver => 'Выше бюджета';

  @override
  String get maintenanceFleetRangesCostUnder => 'Ниже бюджета';

  @override
  String get maintenanceFleetRangesDistanceHigh => 'Много';

  @override
  String get maintenanceFleetRangesDistanceLow => 'Мало';

  @override
  String get maintenanceFleetRangesDistanceTypical => 'Обычно';

  @override
  String get maintenanceFleetRangesIncomeAboveCost => 'Выше затрат';

  @override
  String get maintenanceFleetRangesIncomeBelowCost => 'Ниже затрат';

  @override
  String get maintenanceFleetRangesIncomeBreakEven => 'Точка безубыточности';

  @override
  String get maintenanceFleetRangesNetBreakEven => 'Точка безубыточности';

  @override
  String get maintenanceFleetRangesNetLoss => 'Убыток';

  @override
  String get maintenanceFleetRangesNetProfit => 'Прибыль';

  @override
  String get maintenanceFleetRangesRemindersClear => 'Всё в порядке';

  @override
  String get maintenanceFleetRangesRemindersDueSoon => 'Скоро';

  @override
  String get maintenanceFleetRangesRemindersOverdue => 'Просрочено';

  @override
  String get maintenanceFleetRanking => 'Рейтинг итога';

  @override
  String maintenanceFleetRemindersDue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count напоминаний',
      many: '$count напоминаний',
      few: '$count напоминания',
      one: '$count напоминание',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceFleetReport => 'Отчёт';

  @override
  String get maintenanceFleetReportTitle => 'Отчёт по парку';

  @override
  String get maintenanceFleetSpend => 'Расходы';

  @override
  String get maintenanceFleetSpendSplit => 'Расходы по технике';

  @override
  String get maintenanceFleetSubtitle => 'Вся техника сразу';

  @override
  String get maintenanceFleetTitle => 'Автопарк';

  @override
  String get maintenanceFleetUnassigned => 'Не назначен';

  @override
  String maintenanceFleetVehicles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count автомобилей',
      many: '$count автомобилей',
      few: '$count автомобиля',
      one: '$count автомобиль',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceFormNotesPlaceholder => 'Дополнительные заметки…';

  @override
  String get maintenanceFuelFormAddFuelLog => 'Добавить заправку';

  @override
  String get maintenanceFuelFormAmount => 'Количество';

  @override
  String get maintenanceFuelFormAmountLitersGreater =>
      'Введите объём больше 0.';

  @override
  String get maintenanceFuelFormAmountRequired =>
      'Количество обязательно — итог считается из него.';

  @override
  String maintenanceFuelFormAmountWithUnit(Object unit) {
    return 'Количество ($unit)';
  }

  @override
  String get maintenanceFuelFormBatteryCapacity => 'Ёмкость батареи (кВт·ч)';

  @override
  String get maintenanceFuelFormBatteryCapacityHint =>
      'Текущая доступная ёмкость — попадает в график состояния батареи';

  @override
  String get maintenanceFuelFormBatteryCapacityInvalid =>
      'Введите корректную ёмкость батареи в кВт·ч.';

  @override
  String get maintenanceFuelFormCalculatedHint =>
      'Измените итог, чтобы пересчитать цену, или введите цену, чтобы задать итог';

  @override
  String get maintenanceFuelFormChargingAutoHint =>
      'Введите любые два значения из кВт·ч, кВт и минут — третье рассчитается само.';

  @override
  String get maintenanceFuelFormChargingCost => 'Стоимость зарядки';

  @override
  String get maintenanceFuelFormChargingCostAutoHint =>
      'Рассчитывается как энергия × цена за кВт·ч.';

  @override
  String get maintenanceFuelFormChargingCostHint =>
      'Стоимость электричества — обязательно';

  @override
  String get maintenanceFuelFormChargingCostPerKwhInvalid =>
      'Введите корректную цену за кВт·ч.';

  @override
  String get maintenanceFuelFormChargingCostRequired =>
      'Введите стоимость зарядки больше 0.';

  @override
  String get maintenanceFuelFormChargingDurationInvalid =>
      'Введите корректную длительность в минутах.';

  @override
  String get maintenanceFuelFormChargingFast => 'Быстрая';

  @override
  String get maintenanceFuelFormChargingKwhRequired =>
      'Введите заряженную энергию в кВт·ч больше 0.';

  @override
  String get maintenanceFuelFormChargingLocation => 'Место зарядки';

  @override
  String get maintenanceFuelFormChargingNetwork => 'Сеть зарядки';

  @override
  String get maintenanceFuelFormChargingNetworkPlaceholder =>
      'Выберите или добавьте сеть';

  @override
  String get maintenanceFuelFormChargingRapid => 'Ускоренная';

  @override
  String get maintenanceFuelFormChargingSlow => 'Медленная (AC)';

  @override
  String get maintenanceFuelFormChargingSpeed => 'Мощность зарядки (кВт)';

  @override
  String get maintenanceFuelFormChargingSpeedInvalid =>
      'Введите корректную мощность зарядки в кВт.';

  @override
  String get maintenanceFuelFormChargingStation => 'Зарядная станция';

  @override
  String get maintenanceFuelFormChargingStationPlaceholder =>
      'например, Зарядка у ТЦ, дом';

  @override
  String get maintenanceFuelFormChargingType => 'Тип зарядки';

  @override
  String get maintenanceFuelFormChargingUltra => 'Ультрабыстрая';

  @override
  String maintenanceFuelFormClashDate(Object date) {
    return 'Другая запись о заправке уже есть $date. Измените дату или время.';
  }

  @override
  String maintenanceFuelFormClashDateTime(Object date, Object time) {
    return 'Другая запись о заправке уже есть $date в $time. Измените дату или время.';
  }

  @override
  String get maintenanceFuelFormCostPerKwh => 'Цена за кВт·ч';

  @override
  String get maintenanceFuelFormCostPerKwhHint =>
      'Цена за кВт·ч в вашей валюте';

  @override
  String maintenanceFuelFormDateBeforeLast(Object date) {
    return 'Не должно быть раньше даты последней записи ($date).';
  }

  @override
  String get maintenanceFuelFormDurationHint => 'Длительность зарядки';

  @override
  String get maintenanceFuelFormDurationMin => 'Длительность (мин)';

  @override
  String get maintenanceFuelFormEdit => 'Изменить заправку';

  @override
  String maintenanceFuelFormEfficiencyPreview(Object value, Object unit) {
    return 'Предпросмотр расхода: $value $unit';
  }

  @override
  String get maintenanceFuelFormEfficiencyPreviewHint =>
      'Добавьте одометр и энергию для расчёта расхода с прошлой записи.';

  @override
  String get maintenanceFuelFormElectricCharge => 'Зарядка';

  @override
  String get maintenanceFuelFormEnergyCharged => 'Заряжено энергии (кВт·ч)';

  @override
  String get maintenanceFuelFormEnergyHint => 'Энергия, переданная в батарею';

  @override
  String get maintenanceFuelFormFuel => 'Топливо';

  @override
  String get maintenanceFuelFormFuelFillup => 'Заправка топливом';

  @override
  String get maintenanceFuelFormFullTank => 'Полный бак';

  @override
  String get maintenanceFuelFormHomeStationDefault => 'Дом';

  @override
  String maintenanceFuelFormLastRecordDate(Object date) {
    return 'Последняя запись: $date (не раньше)';
  }

  @override
  String maintenanceFuelFormLastRecorded(Object value) {
    return 'Последнее: $value (должно быть больше)';
  }

  @override
  String maintenanceFuelFormLiveAvgPower(Object value) {
    return 'Средняя мощность: $value кВт';
  }

  @override
  String get maintenanceFuelFormLocationHome => 'Дом';

  @override
  String get maintenanceFuelFormLocationPublic => 'Общая сеть';

  @override
  String get maintenanceFuelFormMode => 'Заправка или зарядка';

  @override
  String get maintenanceFuelFormNetworkPresets => 'Сети';

  @override
  String get maintenanceFuelFormNew => 'Новая заправка';

  @override
  String get maintenanceFuelFormNotBeforeLast =>
      'Не должно быть раньше последней записи.';

  @override
  String maintenanceFuelFormOdoNext(Object value, Object date) {
    return 'Одометр конфликтует со следующим показанием ($value, $date). Введите меньшее значение или исправьте дату/время.';
  }

  @override
  String maintenanceFuelFormOdoNextTime(
    Object value,
    Object date,
    Object time,
  ) {
    return 'Одометр конфликтует со следующим показанием ($value, $date в $time). Введите меньшее значение или исправьте дату/время.';
  }

  @override
  String maintenanceFuelFormOdoPrev(Object value, Object date) {
    return 'Одометр конфликтует с предыдущим показанием ($value, $date). Введите большее значение или исправьте дату/время.';
  }

  @override
  String maintenanceFuelFormOdoPrevTime(
    Object value,
    Object date,
    Object time,
  ) {
    return 'Одометр конфликтует с предыдущим показанием ($value, $date в $time). Введите большее значение или исправьте дату/время.';
  }

  @override
  String get maintenanceFuelFormOdometer => 'Одометр';

  @override
  String maintenanceFuelFormOdometerGreater(Object value) {
    return 'Должно быть больше последнего значения ($value).';
  }

  @override
  String get maintenanceFuelFormOdometerRequired => 'Одометр обязателен.';

  @override
  String maintenanceFuelFormOdometerWithUnit(Object unit) {
    return 'Одометр ($unit)';
  }

  @override
  String get maintenanceFuelFormPriceHint =>
      'Необязательно — оставьте пустым, он вычисляется из итога';

  @override
  String maintenanceFuelFormPricePer(Object unit) {
    return 'Цена за $unit';
  }

  @override
  String get maintenanceFuelFormPricePerUnit => 'Цена за единицу';

  @override
  String maintenanceFuelFormPricePerUnitLabel(Object unit) {
    return 'Цена за $unit';
  }

  @override
  String get maintenanceFuelFormPriceRequired => 'Введите цену больше 0.';

  @override
  String get maintenanceFuelFormResetTimer => 'Сброс';

  @override
  String get maintenanceFuelFormSessionTimer => 'Таймер сессии зарядки';

  @override
  String get maintenanceFuelFormSpeedHint => 'Мощность зарядки в кВт';

  @override
  String get maintenanceFuelFormStartTimer => 'Старт';

  @override
  String get maintenanceFuelFormStationName => 'Название станции';

  @override
  String get maintenanceFuelFormStationPlaceholder => 'например, Лукойл';

  @override
  String get maintenanceFuelFormStopTimer => 'Стоп';

  @override
  String get maintenanceFuelFormTotal => 'Итого';

  @override
  String get maintenanceFuelFormTotalCost => 'Итого';

  @override
  String maintenanceFuelFormTotalWithUnit(Object unit) {
    return 'Итого ($unit)';
  }

  @override
  String get maintenanceFuelFormVehicle => 'Транспорт';

  @override
  String get maintenanceHistory => 'История';

  @override
  String get maintenanceIncomeAdd => 'Добавить доход';

  @override
  String get maintenanceIncomeAmount => 'Полученная сумма';

  @override
  String get maintenanceIncomeAmountRequired => 'Введите сумму больше 0.';

  @override
  String get maintenanceIncomeDescription => 'Описание';

  @override
  String get maintenanceIncomeDescriptionPlaceholder =>
      'например, Оплата клиента — рейс в аэропорт';

  @override
  String get maintenanceIncomeDriver => 'Водитель';

  @override
  String get maintenanceIncomeEdit => 'Изменить доход';

  @override
  String get maintenanceIncomeEmptyHint =>
      'Записывайте оплаты, перевозки и аренду, чтобы видеть прибыль и выплаты водителям.';

  @override
  String get maintenanceIncomeEmptyTitle => 'Доходов пока нет';

  @override
  String maintenanceIncomeLastRecorded(Object value) {
    return 'Последнее: $value';
  }

  @override
  String get maintenanceIncomeNew => 'Новый доход';

  @override
  String get maintenanceIncomeNotes => 'Заметки';

  @override
  String get maintenanceIncomeNotesPlaceholder => 'Дополнительные заметки…';

  @override
  String maintenanceIncomeOdometerWithUnit(Object unit) {
    return 'Одометр ($unit)';
  }

  @override
  String get maintenanceIncomePaymentMethod => 'Способ оплаты';

  @override
  String get maintenanceIncomePerTrip => 'В среднем за рейс';

  @override
  String get maintenanceIncomeRoute => 'Рейс / маршрут';

  @override
  String maintenanceIncomeRouteLabel(Object date, Object distance) {
    return '$date · $distance км';
  }

  @override
  String get maintenanceIncomeSelectDriver => 'Выберите водителя';

  @override
  String get maintenanceIncomeSelectPayment => 'Выберите способ оплаты';

  @override
  String get maintenanceIncomeSelectRoute => 'Привязать рейс (необязательно)';

  @override
  String get maintenanceIncomeSelectSource => 'Выберите источник';

  @override
  String get maintenanceIncomeSource => 'Источник дохода';

  @override
  String get maintenanceIncomeTitle => 'Доходы';

  @override
  String get maintenanceIncomeTotalIncome => 'Всего доходов';

  @override
  String get maintenanceIncomeVehicle => 'Автомобиль';

  @override
  String get maintenanceListEditorAddEntry => 'Добавить запись';

  @override
  String get maintenanceListEditorEditEntry => 'Изменить запись';

  @override
  String get maintenanceListEditorEmptyHint => 'Нажмите +, чтобы добавить.';

  @override
  String get maintenanceListEditorEmptyTitle => 'Пока ничего нет';

  @override
  String get maintenanceListEditorList => 'Список';

  @override
  String get maintenanceListEditorName => 'Название';

  @override
  String get maintenanceListEditorNotUsed => 'Пока не используется';

  @override
  String get maintenanceListEditorTapToReport => 'Нажмите, чтобы открыть отчёт';

  @override
  String maintenanceListEditorUsedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count записей используют',
      many: '$count записей используют',
      few: '$count записи используют',
      one: '$count запись использует',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceLockCancelled =>
      'Проверка отменена или не пройдена. PIN не изменён.';

  @override
  String get maintenanceLockConfirmPin => 'Повторите новый PIN';

  @override
  String get maintenanceLockInvalidPin => 'Введите PIN из 4–12 цифр.';

  @override
  String get maintenanceLockNewPin => 'Новый PIN (4–12 цифр)';

  @override
  String get maintenanceLockNotOwner =>
      'Сброс доступен только активному владельцу.';

  @override
  String get maintenanceLockPin => 'PIN';

  @override
  String get maintenanceLockPinMismatch => 'PIN-коды не совпадают.';

  @override
  String get maintenanceLockResetFailed =>
      'Не удалось сбросить PIN. Повторите попытку.';

  @override
  String get maintenanceLockResetHint =>
      'Подтвердите личность биометрией или кодом устройства для сброса PIN владельца. Автомобили и записи сохранятся, блокировка останется включённой.';

  @override
  String get maintenanceLockResetPin => 'Забыли PIN? Сбросить PIN';

  @override
  String get maintenanceLockResetPrompt =>
      'Подтвердите личность для сброса PIN myMovo';

  @override
  String get maintenanceLockResetSuccess =>
      'PIN изменён. Используйте новый PIN для разблокировки.';

  @override
  String get maintenanceLockSubtitle => 'Выберите профиль и введите PIN';

  @override
  String get maintenanceLockTitle => 'Приложение заблокировано';

  @override
  String get maintenanceLockUnavailable =>
      'Настройте код устройства или биометрию. Для восстановления нужна обновлённая версия приложения.';

  @override
  String get maintenanceLockUnlock => 'Разблокировать';

  @override
  String get maintenanceLockVerifying => 'Проверка…';

  @override
  String get maintenanceLockWrongPin => 'Неверный PIN. Попробуйте ещё раз.';

  @override
  String get maintenanceLogMissing =>
      'Эта запись больше не существует. Закройте форму и откройте другую запись.';

  @override
  String get maintenanceLogSaveFailed =>
      'Не удалось сохранить запись. Попробуйте снова.';

  @override
  String get maintenanceLogViewAmount => 'Количество';

  @override
  String maintenanceLogViewAttachments(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Вложения ($count)',
      many: 'Вложений ($count)',
      few: 'Вложения ($count)',
      one: 'Вложение ($count)',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceLogViewBatteryCapacity => 'Ёмкость батареи';

  @override
  String get maintenanceLogViewCharging => 'Зарядка';

  @override
  String get maintenanceLogViewChargingCost => 'Стоимость зарядки';

  @override
  String get maintenanceLogViewChargingDetails => 'Детали зарядки';

  @override
  String get maintenanceLogViewChargingStation => 'Зарядная станция';

  @override
  String get maintenanceLogViewChecklist => 'Чек-лист';

  @override
  String get maintenanceLogViewCostPerKwh => 'Цена за кВт·ч';

  @override
  String get maintenanceLogViewCostSummary => 'Итого по стоимости';

  @override
  String get maintenanceLogViewDescription => 'Описание';

  @override
  String get maintenanceLogViewDetails => 'Детали';

  @override
  String get maintenanceLogViewDiscount => 'Скидка';

  @override
  String get maintenanceLogViewDriver => 'Водитель';

  @override
  String get maintenanceLogViewDuration => 'Длительность';

  @override
  String get maintenanceLogViewEdit => 'Изменить';

  @override
  String get maintenanceLogViewEditService => 'Изменить ТО';

  @override
  String get maintenanceLogViewEnergy => 'Энергия';

  @override
  String get maintenanceLogViewFillupDetails => 'Детали заправки';

  @override
  String get maintenanceLogViewFuelStop => 'Заправка';

  @override
  String get maintenanceLogViewFull => 'Полный';

  @override
  String get maintenanceLogViewItems => 'Пункты';

  @override
  String get maintenanceLogViewLocation => 'Место';

  @override
  String get maintenanceLogViewLocationHome => 'Дом';

  @override
  String get maintenanceLogViewLocationPublic => 'Сеть';

  @override
  String get maintenanceLogViewNature => 'Характер работ';

  @override
  String get maintenanceLogViewNotFound => 'Запись не найдена';

  @override
  String get maintenanceLogViewNotFoundHint => 'Возможно, она была удалена.';

  @override
  String get maintenanceLogViewNotes => 'Заметки';

  @override
  String get maintenanceLogViewOdometer => 'Одометр';

  @override
  String get maintenanceLogViewPayment => 'Оплата';

  @override
  String get maintenanceLogViewPricePerLiter => 'Цена за литр';

  @override
  String get maintenanceLogViewProgress => 'Прогресс';

  @override
  String get maintenanceLogViewRecord => 'Запись';

  @override
  String get maintenanceLogViewService => 'Сервис';

  @override
  String get maintenanceLogViewSpeed => 'Мощность';

  @override
  String get maintenanceLogViewStation => 'Станция';

  @override
  String get maintenanceLogViewTank => 'Бак';

  @override
  String get maintenanceLogViewTankFull => 'Бак: полный';

  @override
  String get maintenanceLogViewTitle => 'Название';

  @override
  String get maintenanceLogViewTotalCost => 'Итоговая стоимость';

  @override
  String get maintenanceLogViewVehicle => 'Автомобиль';

  @override
  String get maintenanceManageDataCategoriesCargoType => 'Типы грузов';

  @override
  String get maintenanceManageDataCategoriesDriver => 'Водители';

  @override
  String get maintenanceManageDataCategoriesExpenseCategory =>
      'Категории расходов';

  @override
  String get maintenanceManageDataCategoriesFuelType => 'Типы топлива';

  @override
  String get maintenanceManageDataCategoriesGasStation => 'АЗС';

  @override
  String get maintenanceManageDataCategoriesPaymentMethod => 'Способы оплаты';

  @override
  String get maintenanceManageDataCategoriesPlace => 'Места';

  @override
  String get maintenanceManageDataCategoriesReason => 'Причины';

  @override
  String get maintenanceManageDataCategoriesServiceType => 'Типы сервиса';

  @override
  String get maintenanceManageDataCategoriesUnit => 'Единицы';

  @override
  String get maintenanceManageDataFixedFuelTypes =>
      'Типы топлива предопределены и не редактируются. Выберите тип при настройке автомобиля.';

  @override
  String get maintenanceManageDataLists => 'Списки';

  @override
  String maintenanceManageDataSavedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count сохранено',
      many: '$count сохранено',
      few: '$count сохранено',
      one: '$count сохранён',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceManageDataSubtitle =>
      'Списки, используемые при записи топлива, расходов и сервиса.';

  @override
  String get maintenanceManageDataTitle => 'Управление данными';

  @override
  String maintenanceMonthlyRecapBetter(Object percent) {
    return 'Расход топлива на $percent% ниже предыдущего месяца';
  }

  @override
  String maintenanceMonthlyRecapIncome(Object value) {
    return 'Доход: $value';
  }

  @override
  String get maintenanceMonthlyRecapSame =>
      'Расход топлива не изменился за месяц';

  @override
  String get maintenanceMonthlyRecapSummary =>
      'Расходы за месяц · записанный пробег · расход топлива';

  @override
  String maintenanceMonthlyRecapWorse(Object percent) {
    return 'Расход топлива на $percent% выше предыдущего месяца';
  }

  @override
  String get maintenanceNoVehicle => 'Нет автомобиля';

  @override
  String get maintenanceQuickLogAmount => 'Сумма';

  @override
  String get maintenanceQuickLogAmountGreater => 'Введите сумму больше 0.';

  @override
  String get maintenanceQuickLogAmountPlaceholder => 'например, 25.50';

  @override
  String get maintenanceQuickLogCategoriesCleaning => 'Мойка';

  @override
  String get maintenanceQuickLogCategoriesFuel => 'Топливо';

  @override
  String get maintenanceQuickLogCategoriesInsurance => 'Страховка';

  @override
  String get maintenanceQuickLogCategoriesMaintenance => 'Обслуживание';

  @override
  String get maintenanceQuickLogCategoriesOther => 'Другое';

  @override
  String get maintenanceQuickLogCategoriesParking => 'Парковка';

  @override
  String get maintenanceQuickLogCategoriesTolls => 'Платные дороги';

  @override
  String get maintenanceQuickLogCategory => 'Категория';

  @override
  String get maintenanceQuickLogCategoryRequired => 'Категория обязательна.';

  @override
  String get maintenanceQuickLogCustomCategory => 'Или введите свою категорию';

  @override
  String get maintenanceQuickLogDescription => 'Описание';

  @override
  String get maintenanceQuickLogDescriptionPlaceholder =>
      'например, Замена масла';

  @override
  String get maintenanceQuickLogDiscount => 'Скидка';

  @override
  String get maintenanceQuickLogDiscountExceedsAmount =>
      'Скидка не может превышать сумму.';

  @override
  String get maintenanceQuickLogExpense => 'Расход';

  @override
  String get maintenanceQuickLogFuel => 'Топливо';

  @override
  String get maintenanceQuickLogOdometer => 'Показание одометра';

  @override
  String get maintenanceQuickLogPriceHint =>
      'Обязательно — литры и итог считаются из неё';

  @override
  String get maintenanceQuickLogTitle => 'Запись';

  @override
  String get maintenanceQuickLogTotalCost => 'Итого';

  @override
  String get maintenanceQuickLogTotalMustBeGreater =>
      'Итог должен быть больше 0.';

  @override
  String get maintenanceQuickLogVehicle => 'Автомобиль';

  @override
  String maintenanceQuickLogVehicleOdometer(Object value) {
    return 'Пробег авто: $value';
  }

  @override
  String get maintenanceReadingFormAddReading => 'Добавить показание';

  @override
  String maintenanceReadingFormCurrentOdometer(Object unit) {
    return 'Текущий одометр ($unit)';
  }

  @override
  String get maintenanceReadingFormDriver => 'Водитель';

  @override
  String get maintenanceReadingFormEdit => 'Изменить показание';

  @override
  String maintenanceReadingFormLastRecorded(Object value) {
    return 'Последнее: $value (должно быть больше)';
  }

  @override
  String get maintenanceReadingFormNew => 'Новое показание';

  @override
  String get maintenanceReadingFormNote => 'Заметка';

  @override
  String get maintenanceReadingFormNotePlaceholder => 'Дополнительная заметка…';

  @override
  String maintenanceReadingFormOdometerGreater(Object value) {
    return 'Должно быть больше последнего значения ($value).';
  }

  @override
  String get maintenanceReadingFormOdometerPlaceholder => 'например, 45000';

  @override
  String get maintenanceReadingFormSelectDriver => 'Выберите водителя';

  @override
  String get maintenanceReadingFormVehicle => 'Автомобиль';

  @override
  String get maintenanceRecordTypesChecklist => 'Чек-лист';

  @override
  String get maintenanceRecordTypesExpense => 'Расход';

  @override
  String get maintenanceRecordTypesFuel => 'Топливо';

  @override
  String get maintenanceRecordTypesIncome => 'Доход';

  @override
  String get maintenanceRecordTypesReading => 'Показание счётчика';

  @override
  String get maintenanceRecordTypesReminder => 'Напоминание';

  @override
  String get maintenanceRecordTypesRoute => 'Маршрут';

  @override
  String get maintenanceRecordTypesService => 'Обслуживание';

  @override
  String get maintenanceReminderFormByDate => 'Дата';

  @override
  String maintenanceReminderFormByOdometer(Object unit) {
    return 'Одометр ($unit)';
  }

  @override
  String get maintenanceReminderFormCreate => 'Создать напоминание';

  @override
  String maintenanceReminderFormCurrent(Object value) {
    return 'Текущее: $value';
  }

  @override
  String get maintenanceReminderFormDays => 'Дни';

  @override
  String get maintenanceReminderFormDoneHintExpense =>
      'Отметка «выполнено» запишет новый расход.';

  @override
  String get maintenanceReminderFormDoneHintExpenseRecurring =>
      'Отметка «выполнено» запишет новый расход. Затем перейдёт к следующему срабатыванию.';

  @override
  String get maintenanceReminderFormDoneHintService =>
      'Отметка «выполнено» запишет новое ТО.';

  @override
  String get maintenanceReminderFormDoneHintServiceRecurring =>
      'Отметка «выполнено» запишет новое ТО. Затем перейдёт к следующему срабатыванию.';

  @override
  String get maintenanceReminderFormDueOdometer => 'Пробег срабатывания';

  @override
  String get maintenanceReminderFormDueOdometerPlaceholder => 'например, 50000';

  @override
  String maintenanceReminderFormDueOdometerWithUnit(Object unit) {
    return 'Пробег срабатывания ($unit)';
  }

  @override
  String get maintenanceReminderFormEdit => 'Изменить напоминание';

  @override
  String get maintenanceReminderFormEvery => 'Каждые';

  @override
  String get maintenanceReminderFormEveryPlaceholder => 'например, 2';

  @override
  String get maintenanceReminderFormExpense => 'Расход';

  @override
  String get maintenanceReminderFormExpenseType => 'Тип расхода';

  @override
  String get maintenanceReminderFormFrequency => 'Частота';

  @override
  String get maintenanceReminderFormIntervalInvalid =>
      'Введите интервал повтора больше 0.';

  @override
  String get maintenanceReminderFormMaintenance => 'Обслуживание';

  @override
  String get maintenanceReminderFormMonths => 'Месяцы';

  @override
  String get maintenanceReminderFormNew => 'Новое напоминание';

  @override
  String get maintenanceReminderFormNotes => 'Заметки';

  @override
  String get maintenanceReminderFormOneTime => 'Один раз';

  @override
  String get maintenanceReminderFormPeriod => 'Период';

  @override
  String get maintenanceReminderFormRecurring => 'Повторяющееся';

  @override
  String get maintenanceReminderFormRemindMeBy => 'Напомнить по';

  @override
  String get maintenanceReminderFormReminderType => 'Тип напоминания';

  @override
  String maintenanceReminderFormRepeatEvery(Object unit) {
    return 'Повторять каждые ($unit)';
  }

  @override
  String get maintenanceReminderFormRepeatEveryPlaceholder => 'например, 5000';

  @override
  String get maintenanceReminderFormRepeatInvalid =>
      'Введите целое число повторов.';

  @override
  String get maintenanceReminderFormRepeatTimes =>
      'Число повторов (пусто = навсегда)';

  @override
  String get maintenanceReminderFormRepeatTimesPlaceholder => 'например, 3';

  @override
  String get maintenanceReminderFormSaveAndAddAnother =>
      'Сохранить и добавить ещё';

  @override
  String get maintenanceReminderFormSaveChanges => 'Сохранить изменения';

  @override
  String get maintenanceReminderFormSaving => 'Сохранение…';

  @override
  String get maintenanceReminderFormSelectExpenseType =>
      'Выберите тип расхода.';

  @override
  String get maintenanceReminderFormSelectServiceType =>
      'Выберите тип сервиса.';

  @override
  String get maintenanceReminderFormSelectTemplate => 'Выбрать шаблон';

  @override
  String get maintenanceReminderFormSelectType => 'Выберите тип';

  @override
  String get maintenanceReminderFormServiceType => 'Тип сервиса';

  @override
  String get maintenanceReminderFormTemplate => 'Шаблон';

  @override
  String get maintenanceReminderFormVehicle => 'Автомобиль';

  @override
  String get maintenanceReminderFormWeeks => 'Недели';

  @override
  String get maintenanceReminderLogSaveFailed =>
      'Не удалось сохранить запись. Напоминание не изменено. Попробуйте ещё раз.';

  @override
  String get maintenanceRemindersTitle => 'Напоминания';

  @override
  String get maintenanceReportsAcrossTanks => 'по бакам';

  @override
  String get maintenanceReportsAll => 'Все';

  @override
  String get maintenanceReportsAvgCostPerKwh => 'Средняя цена за кВт·ч';

  @override
  String get maintenanceReportsAvgEfficiency => 'Средний расход';

  @override
  String get maintenanceReportsAvgElectricEfficiency => 'Средний расход';

  @override
  String get maintenanceReportsBatteryHealth => 'Состояние батареи';

  @override
  String get maintenanceReportsBatteryHealthBaseline => 'Начальная';

  @override
  String get maintenanceReportsBatteryHealthHint =>
      'Укажите ёмкость батареи в зарядке, чтобы отслеживать деградацию по одометру.';

  @override
  String get maintenanceReportsBatteryHealthLatest => 'Текущая';

  @override
  String get maintenanceReportsBatteryHealthLost => 'Потеря ёмкости';

  @override
  String get maintenanceReportsBatteryHealthStable =>
      'Заметной потери пока нет';

  @override
  String get maintenanceReportsChargingAnalytics => 'Аналитика зарядок';

  @override
  String get maintenanceReportsChargingEffHint =>
      'Добавьте минимум две зарядки с одометром, чтобы увидеть динамику.';

  @override
  String get maintenanceReportsChargingEffTrend => 'Динамика расхода';

  @override
  String get maintenanceReportsCostPerHour => 'Затраты / час';

  @override
  String get maintenanceReportsDriverReports => 'Driver reports';

  @override
  String get maintenanceReportsEfficiencyHint =>
      'Запишите хотя бы две заправки с пробегом, чтобы увидеть динамику.';

  @override
  String get maintenanceReportsEfficiencyTrend => 'Динамика расхода';

  @override
  String get maintenanceReportsExpense => 'Расходы';

  @override
  String get maintenanceReportsExpensesByCategory => 'Расходы по категориям';

  @override
  String maintenanceReportsFilterAll(int count) {
    return 'Все ($count)';
  }

  @override
  String maintenanceReportsFilterExpense(int count) {
    return 'Расходы ($count)';
  }

  @override
  String maintenanceReportsFilterFuel(int count) {
    return 'Топливо ($count)';
  }

  @override
  String maintenanceReportsFilterService(int count) {
    return 'Сервис ($count)';
  }

  @override
  String get maintenanceReportsFuel => 'Топливо';

  @override
  String maintenanceReportsHomeCheaper(Object value) {
    return 'Домашняя зарядка дешевле на $value за кВт·ч.';
  }

  @override
  String get maintenanceReportsHomeLabel => 'Дом';

  @override
  String get maintenanceReportsHourMeterHint =>
      'Записывайте замеры и расходы, чтобы видеть затраты на час работы.';

  @override
  String get maintenanceReportsHourMeterTitle => 'Счётчик моточасов';

  @override
  String get maintenanceReportsHoursTracked => 'Наработано часов';

  @override
  String maintenanceReportsIncomeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries',
      one: '$count entry',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceReportsIncomePerHour => 'Доход / час';

  @override
  String get maintenanceReportsIncomePerTrip => 'Per trip';

  @override
  String get maintenanceReportsIncomeTitle => 'Income & reimbursements';

  @override
  String get maintenanceReportsIncomeTotal => 'Income';

  @override
  String get maintenanceReportsLocationCompareHint =>
      'Отмечайте зарядки как домашние или сетевые, чтобы сравнить стоимость.';

  @override
  String get maintenanceReportsLocationCostCompare => 'Дом против сети';

  @override
  String get maintenanceReportsLogFirstRecord =>
      'Добавьте запись, чтобы увидеть историю.';

  @override
  String get maintenanceReportsLogFuelNow => 'Записать заправку';

  @override
  String maintenanceReportsMarkDoneTitle(Object title) {
    return 'Отметить «$title» выполненным';
  }

  @override
  String get maintenanceReportsMonthlySpend => 'Расходы по месяцам';

  @override
  String get maintenanceReportsNetAfterCosts => 'Net';

  @override
  String maintenanceReportsNoCategoryExpenses(Object category) {
    return 'Нет расходов «$category» за этот период.';
  }

  @override
  String get maintenanceReportsNoExpenses => 'Расходов пока нет.';

  @override
  String get maintenanceReportsNoServices => 'В этом периоде нет записей ТО.';

  @override
  String maintenanceReportsPreventiveShare(Object value) {
    return 'Профилактика — $value% затрат на ТО';
  }

  @override
  String maintenanceReportsPublicCheaper(Object value) {
    return 'Зарядка в сети дешевле на $value за кВт·ч.';
  }

  @override
  String get maintenanceReportsPublicLabel => 'Сеть';

  @override
  String get maintenanceReportsRange12m => '12 месяцев';

  @override
  String get maintenanceReportsRange30 => '30 дней';

  @override
  String get maintenanceReportsRange7 => '7 дней';

  @override
  String get maintenanceReportsRangeAll => 'Все';

  @override
  String maintenanceReportsServiceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count работ',
      many: '$count работ',
      few: '$count работы',
      one: '$count работа',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceReportsServiceSpendSplit => 'Затраты на ТО';

  @override
  String maintenanceReportsShowing(Object shown, Object total) {
    return 'Показано $shown из $total записей';
  }

  @override
  String maintenanceReportsShowingFiltered(Object shown, Object total) {
    return 'Показано $shown из $total записей (с фильтром)';
  }

  @override
  String get maintenanceReportsThisMonth => 'В этом месяце';

  @override
  String get maintenanceReportsTitle => 'Отчёты';

  @override
  String get maintenanceReportsTotalEnergy => 'Всего энергии';

  @override
  String maintenanceReportsTotalExpenses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Итого · $count расходов',
      many: 'Итого · $count расходов',
      few: 'Итого · $count расхода',
      one: 'Итого · $count расход',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceReportsTotalSpend => 'всего потрачено';

  @override
  String get maintenanceReportsTripEconomics => 'Trip economics';

  @override
  String maintenanceReportsTripTotals(Object income, Object pay, Object net) {
    return 'Routes: $income income · $pay reimbursements · $net net';
  }

  @override
  String get maintenanceReportsTryDifferentSearch =>
      'Попробуйте другой запрос или фильтр.';

  @override
  String get maintenanceRouteFormAddRoute => 'Добавить маршрут';

  @override
  String get maintenanceRouteFormAmount => 'Количество';

  @override
  String get maintenanceRouteFormCargoRequired => 'Выберите тип груза.';

  @override
  String get maintenanceRouteFormCargoType => 'Тип груза';

  @override
  String get maintenanceRouteFormContractor => 'Заказчик';

  @override
  String get maintenanceRouteFormContractorPlaceholder =>
      'например, ООО «Логистика»';

  @override
  String get maintenanceRouteFormDestination => 'Назначение';

  @override
  String get maintenanceRouteFormDestinationRequired =>
      'Выберите место назначения.';

  @override
  String maintenanceRouteFormDistance(Object value) {
    return 'Расстояние: $value';
  }

  @override
  String maintenanceRouteFormDistanceValue(Object value, Object unit) {
    return 'Расстояние: $value $unit';
  }

  @override
  String get maintenanceRouteFormDriver => 'Водитель';

  @override
  String get maintenanceRouteFormDriverReimbursement => 'Driver reimbursement';

  @override
  String get maintenanceRouteFormEdit => 'Изменить маршрут';

  @override
  String get maintenanceRouteFormEndOdoInvalid =>
      'Введите корректный конечный пробег.';

  @override
  String get maintenanceRouteFormEndOdometer => 'Конечный пробег';

  @override
  String get maintenanceRouteFormFreight => 'Грузоперевозка';

  @override
  String get maintenanceRouteFormFreightInvalid =>
      'Введите корректную стоимость перевозки.';

  @override
  String get maintenanceRouteFormFreightPlaceholder => 'например, 300.00';

  @override
  String get maintenanceRouteFormFreightValue => 'Стоимость перевозки';

  @override
  String get maintenanceRouteFormInstallments =>
      'Платежи (пусто = полная оплата)';

  @override
  String get maintenanceRouteFormInstallmentsInvalid =>
      'Введите целое число платежей.';

  @override
  String get maintenanceRouteFormNew => 'Новый маршрут';

  @override
  String get maintenanceRouteFormNote => 'Заметка';

  @override
  String get maintenanceRouteFormNotePlaceholder => 'Дополнительная заметка…';

  @override
  String get maintenanceRouteFormOrigin => 'Отправление';

  @override
  String get maintenanceRouteFormRateInvalid =>
      'Введите корректную ставку за единицу.';

  @override
  String get maintenanceRouteFormReason => 'Причина';

  @override
  String get maintenanceRouteFormRouteType => 'Тип маршрута';

  @override
  String get maintenanceRouteFormSelectCargo => 'Выберите тип груза';

  @override
  String get maintenanceRouteFormSelectDestination =>
      'Выберите место назначения';

  @override
  String get maintenanceRouteFormSelectDriver => 'Выберите водителя';

  @override
  String get maintenanceRouteFormSelectOrigin => 'Выберите место отправления';

  @override
  String get maintenanceRouteFormSelectOriginError =>
      'Выберите место отправления.';

  @override
  String get maintenanceRouteFormSelectReason => 'Выберите причину';

  @override
  String get maintenanceRouteFormSelectUnit => 'Выберите единицу';

  @override
  String maintenanceRouteFormStartHint(Object value) {
    return 'Текущий пробег авто: $value (старт не меньше)';
  }

  @override
  String get maintenanceRouteFormStartOdoInvalid =>
      'Введите корректный начальный пробег.';

  @override
  String maintenanceRouteFormStartOdoTooSmall(Object value) {
    return 'Не должно быть меньше текущего пробега авто ($value).';
  }

  @override
  String get maintenanceRouteFormStartOdometer => 'Начальный пробег';

  @override
  String get maintenanceRouteFormTotal => 'Итого';

  @override
  String get maintenanceRouteFormTrip => 'Поездка';

  @override
  String get maintenanceRouteFormTripIncome => 'Trip income';

  @override
  String maintenanceRouteFormTripNet(Object value) {
    return 'Trip net: $value';
  }

  @override
  String get maintenanceRouteFormUnit => 'Единица';

  @override
  String maintenanceRouteFormValuePer(Object unit) {
    return 'Ставка за $unit';
  }

  @override
  String get maintenanceRouteFormVehicle => 'Автомобиль';

  @override
  String get maintenanceRouteFormVolume => 'Объём';

  @override
  String get maintenanceRouteFormWeight => 'Вес';

  @override
  String get maintenanceSafetyAdblue => 'Уровень AdBlue';

  @override
  String get maintenanceSafetyBrakes => 'Тормозные колодки';

  @override
  String get maintenanceSafetyChecked => 'Проверено';

  @override
  String maintenanceSafetyConfigure(Object name) {
    return 'Настроить проверку: $name';
  }

  @override
  String get maintenanceSafetyDaysLabel => 'Дни (1-365)';

  @override
  String get maintenanceSafetyDue => 'Пора проверить';

  @override
  String get maintenanceSafetyFirst =>
      'Напомнить по первому достигнутому порогу.';

  @override
  String get maintenanceSafetyFree =>
      'Плановый осмотр можно записать без затрат.';

  @override
  String get maintenanceSafetyGuidance =>
      'Это напоминания об осмотре, а не сроки замены. Следуйте руководству автомобиля. Проверяйте давление в холодных шинах ежемесячно и перед дальней поездкой. Спущенная шина требует немедленного внимания.';

  @override
  String maintenanceSafetyInterval(Object logs, Object days) {
    return 'Каждые $logs записей или $days дней';
  }

  @override
  String get maintenanceSafetyInvalid =>
      'Введите целые числа в указанных пределах.';

  @override
  String get maintenanceSafetyLater => 'Напомнить завтра';

  @override
  String maintenanceSafetyLog(Object name) {
    return 'Записать проверку: $name';
  }

  @override
  String get maintenanceSafetyLogCheck => 'Записать';

  @override
  String get maintenanceSafetyLogsLabel => 'Сохранённые записи (1-100)';

  @override
  String get maintenanceSafetyOpenPopup =>
      'Просмотр проверок и настройка в параметрах автомобиля';

  @override
  String get maintenanceSafetyPause => 'Приостановить напоминание';

  @override
  String get maintenanceSafetyPaused =>
      'Приостановлено - настройте для включения';

  @override
  String get maintenanceSafetyPromptAdblue =>
      'Проверьте уровень AdBlue/DEF и долейте по показаниям.';

  @override
  String get maintenanceSafetyPromptBrakes =>
      'Проверьте тормозные колодки или запишитесь на осмотр.';

  @override
  String get maintenanceSafetyPromptTires =>
      'Проверьте давление и состояние шин.';

  @override
  String get maintenanceSafetyPromptWasher =>
      'Проверьте жидкость омывателя и долейте при необходимости.';

  @override
  String maintenanceSafetyRemaining(int count, Object date) {
    return 'Осталось $count записей - до $date';
  }

  @override
  String get maintenanceSafetySettingsHint =>
      'Встроенные проверки для каждого автомобиля';

  @override
  String get maintenanceSafetySubtitle =>
      'Напоминания по новым записям или прошедшему времени.';

  @override
  String get maintenanceSafetyTires => 'Давление в шинах';

  @override
  String get maintenanceSafetyTitle => 'Проверки безопасности';

  @override
  String get maintenanceSafetyWasher => 'Жидкость омывателя';

  @override
  String maintenanceServiceDue(Object vehicle, Object date) {
    return 'Техобслуживание $vehicle — $date';
  }

  @override
  String get maintenanceServiceFormAddService => 'Добавить сервис';

  @override
  String get maintenanceServiceFormAddType => 'Добавить новый тип…';

  @override
  String get maintenanceServiceFormCostPerType => 'Сумма по типам';

  @override
  String get maintenanceServiceFormDiscount => 'Скидка';

  @override
  String get maintenanceServiceFormDriver => 'Водитель';

  @override
  String get maintenanceServiceFormEdit => 'Изменить ТО';

  @override
  String get maintenanceServiceFormKindCorrective => 'Ремонт';

  @override
  String get maintenanceServiceFormKindOther => 'Другое';

  @override
  String get maintenanceServiceFormKindPreventive => 'Профилактика';

  @override
  String maintenanceServiceFormLastRecorded(Object value) {
    return 'Последнее: $value';
  }

  @override
  String get maintenanceServiceFormLocation => 'Место';

  @override
  String get maintenanceServiceFormNature => 'Характер работ';

  @override
  String get maintenanceServiceFormNew => 'Новое ТО';

  @override
  String get maintenanceServiceFormNotes => 'Заметки';

  @override
  String maintenanceServiceFormOdometer(Object unit) {
    return 'Одометр ($unit)';
  }

  @override
  String get maintenanceServiceFormOdometerPlaceholder => 'например, 48000';

  @override
  String get maintenanceServiceFormPayment => 'Способ оплаты';

  @override
  String maintenanceServiceFormRemoveType(Object name) {
    return 'Убрать $name';
  }

  @override
  String get maintenanceServiceFormSaveChanges => 'Сохранить изменения';

  @override
  String get maintenanceServiceFormSaving => 'Сохранение…';

  @override
  String get maintenanceServiceFormSelectDriver => 'Выберите водителя';

  @override
  String get maintenanceServiceFormSelectLocation => 'Выберите место';

  @override
  String get maintenanceServiceFormSelectPayment => 'Выберите способ оплаты';

  @override
  String get maintenanceServiceFormSelectServiceTypes =>
      'Выберите типы сервиса';

  @override
  String get maintenanceServiceFormSelectType =>
      'Выберите хотя бы один тип сервиса.';

  @override
  String maintenanceServiceFormServiceType(int count) {
    return 'Тип сервиса ($count)';
  }

  @override
  String get maintenanceServiceFormServiceTypeLabel => 'Тип сервиса';

  @override
  String get maintenanceServiceFormTitle => 'Название';

  @override
  String get maintenanceServiceFormTitlePlaceholder =>
      'например, Ежегодный осмотр у дилера';

  @override
  String get maintenanceServiceFormTotal => 'Итого';

  @override
  String get maintenanceServiceFormTypesTitle => 'Типы сервиса';

  @override
  String get maintenanceServiceFormVehicle => 'Автомобиль';

  @override
  String get maintenanceStatusDueSoon => 'Скоро срок';

  @override
  String get maintenanceStatusOnTrack => 'В норме';

  @override
  String get maintenanceStatusOverdue => 'Просрочено';

  @override
  String get maintenanceSuggestedByDate => 'По сроку оплаты';

  @override
  String get maintenanceSuggestedByMileage => 'По пробегу или дате';

  @override
  String get maintenanceSuggestedCustom => 'Плановое обслуживание';

  @override
  String get maintenanceSuggestedHint =>
      'Настройте напоминание или периодическое ТО. Проверьте даты и интервалы перед сохранением.';

  @override
  String get maintenanceSuggestedInsurance => 'Страхование';

  @override
  String get maintenanceSuggestedOilChange => 'Замена масла';

  @override
  String get maintenanceSuggestedSetup => 'Настроить';

  @override
  String maintenanceSuggestedSetupNamed(Object name) {
    return 'Настроить $name';
  }

  @override
  String get maintenanceSuggestedTaxes => 'Налоги';

  @override
  String get maintenanceSuggestedTireRotation => 'Перестановка шин';

  @override
  String get maintenanceSuggestedTitle => 'Рекомендуем';

  @override
  String get maintenanceTimelineChecklist => 'Чек-лист';

  @override
  String get maintenanceTimelineFuelStop => 'Заправка';

  @override
  String get maintenanceTitle => 'Обслуживание';

  @override
  String get maintenanceUnifiedAdd => 'Добавить';

  @override
  String get maintenanceUnifiedAll => 'Все';

  @override
  String get maintenanceUnifiedAllClear => 'Скорых сроков нет';

  @override
  String get maintenanceUnifiedCompletedMonth => 'Выполнено в этом месяце';

  @override
  String maintenanceUnifiedConfirmServiceLog(Object title) {
    return 'Открыть запись обслуживания «$title»? Напоминание завершится только после сохранения записи.';
  }

  @override
  String maintenanceUnifiedConfirmServiced(Object title) {
    return 'Завершить «$title» сейчас? Повторяющиеся задачи перейдут к следующему сроку.';
  }

  @override
  String get maintenanceUnifiedCreateAnyway => 'Создать другую';

  @override
  String get maintenanceUnifiedDashboardTitle => 'Напоминания';

  @override
  String maintenanceUnifiedDuplicateMessage(Object name) {
    return 'Для автомобиля уже есть открытая задача «$name». Открыть её или создать другую?';
  }

  @override
  String get maintenanceUnifiedDuplicateTitle =>
      'Похожая задача уже существует';

  @override
  String get maintenanceUnifiedEditRepeating =>
      'Изменить повторяющееся напоминание';

  @override
  String get maintenanceUnifiedEmpty => 'В этом фильтре нет записей.';

  @override
  String maintenanceUnifiedEveryDays(int count) {
    return 'Каждые $count дней';
  }

  @override
  String maintenanceUnifiedEveryDistance(Object value) {
    return 'Каждые $value';
  }

  @override
  String get maintenanceUnifiedLog => 'Записать';

  @override
  String get maintenanceUnifiedLogExpense => 'Записать расход';

  @override
  String get maintenanceUnifiedLogService => 'Записать обслуживание';

  @override
  String get maintenanceUnifiedLogServiceHint =>
      'Сохранение обслуживания завершит текущий цикл и обновит следующую дату или пробег.';

  @override
  String get maintenanceUnifiedMarkDone => 'Отметить выполненным';

  @override
  String get maintenanceUnifiedMarkServiced => 'Обслуживание выполнено';

  @override
  String get maintenanceUnifiedNewService => 'Повторяющееся напоминание';

  @override
  String get maintenanceUnifiedNoDate => 'Без даты';

  @override
  String get maintenanceUnifiedOneTime => 'Разовая';

  @override
  String get maintenanceUnifiedOpenExisting => 'Открыть существующую';

  @override
  String get maintenanceUnifiedOverdue => 'Просрочено';

  @override
  String maintenanceUnifiedOverdueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count просроченных пунктов',
      one: '$count просроченный пункт',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceUnifiedReminder => 'Напоминание';

  @override
  String get maintenanceUnifiedRepeating => 'Повторяющаяся';

  @override
  String get maintenanceUnifiedRetry =>
      'Не удалось загрузить напоминания. Нажмите для повтора.';

  @override
  String get maintenanceUnifiedSafety => 'Проверка безопасности';

  @override
  String get maintenanceUnifiedScopeHint =>
      'Напоминания и регулярное обслуживание автомобиля.';

  @override
  String get maintenanceUnifiedService => 'Периодическое ТО';

  @override
  String get maintenanceUnifiedSoon => 'Скоро';

  @override
  String maintenanceUnifiedSoonCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count пунктов скоро',
      one: '$count пункт скоро',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceUnifiedUpcoming => 'В будущем';

  @override
  String get maintenanceUnifiedViewCheck => 'Открыть проверку';

  @override
  String get maintenanceUnifiedWhicheverFirst => 'Что наступит раньше';

  @override
  String get maintenanceUsersActive => 'Активен';

  @override
  String get maintenanceUsersAdd => 'Новый пользователь';

  @override
  String get maintenanceUsersAppLock => 'Блокировка приложения';

  @override
  String get maintenanceUsersAppLockHint => 'Установить PIN-код для блокировки';

  @override
  String get maintenanceUsersChangePin => 'Изменить PIN';

  @override
  String maintenanceUsersDeleteMessage(Object name) {
    return 'Удалить $name? Записи сохранятся, но без назначения.';
  }

  @override
  String get maintenanceUsersDeleteTitle => 'Удалить пользователя';

  @override
  String get maintenanceUsersEdit => 'Изменить пользователя';

  @override
  String get maintenanceUsersEmptyTitle => 'Пользователей пока нет';

  @override
  String get maintenanceUsersInactive => 'Неактивен';

  @override
  String get maintenanceUsersLockApp => 'Блокировать приложение';

  @override
  String get maintenanceUsersLockHint =>
      'Требовать пользователя и PIN при запуске.';

  @override
  String get maintenanceUsersName => 'Имя';

  @override
  String get maintenanceUsersNamePlaceholder => 'например, Управляющий парком';

  @override
  String get maintenanceUsersNameRequired => 'Укажите имя.';

  @override
  String get maintenanceUsersNoAccess =>
      'Управлять пользователями может только владелец.';

  @override
  String get maintenanceUsersNoPinSet => 'PIN не установлен';

  @override
  String get maintenanceUsersOwner => 'Владелец';

  @override
  String get maintenanceUsersPin => 'PIN';

  @override
  String get maintenanceUsersPinPlaceholder => '4+ цифр';

  @override
  String get maintenanceUsersPinSet => 'PIN задан';

  @override
  String get maintenanceUsersReadOnlyHint =>
      'Ваша роль только для просмотра — записи добавлять нельзя.';

  @override
  String get maintenanceUsersRoleDriver => 'Водитель';

  @override
  String get maintenanceUsersRoleManager => 'Управляющий';

  @override
  String get maintenanceUsersRoleOwner => 'Владелец';

  @override
  String get maintenanceUsersRoleViewer => 'Наблюдатель';

  @override
  String get maintenanceUsersRoleHintDriver =>
      'Вносит рейсы, заправки, ТО и замеры — без удаления.';

  @override
  String get maintenanceUsersRoleHintManager =>
      'Ежедневные операции без управления пользователями и настройками.';

  @override
  String get maintenanceUsersRoleHintOwner =>
      'Полный доступ, включая пользователей и настройки.';

  @override
  String get maintenanceUsersRoleHintViewer =>
      'Только просмотр всех записей и отчётов.';

  @override
  String get maintenanceUsersRoleLabel => 'Роль';

  @override
  String get maintenanceUsersSetPin => 'Установить PIN';

  @override
  String get maintenanceUsersSignOut => 'Выйти';

  @override
  String get maintenanceUsersSubtitle => 'Кто может пользоваться приложением';

  @override
  String get maintenanceUsersTitle => 'Пользователи и роли';

  @override
  String get maintenanceUsersYou => '(вы)';

  @override
  String get reportsChartsExpenseExpenseByCategory => 'Расходы по категориям';

  @override
  String get reportsChartsExpenseMonthlyExpenseTrend => 'Расходы по месяцам';

  @override
  String get reportsChartsExpenseTopExpenseCategories =>
      'Крупнейшие категории расходов';

  @override
  String get reportsChartsExpenseVehicleDistanceComparisonHours =>
      'Использование по автомобилям (часы)';

  @override
  String get reportsChartsExpenseVehicleDistanceComparisonKm =>
      'Пробег по автомобилям (км)';

  @override
  String get reportsChartsExpenseVehicleDistanceComparisonMi =>
      'Пробег по автомобилям (мили)';

  @override
  String get reportsChartsExpenseVehicleMoneyComparison =>
      'Расходы и доходы по автомобилям';

  @override
  String get reportsChartsGeneralCostDistribution => 'Разбивка затрат';

  @override
  String get reportsChartsGeneralIncomeVsExpense => 'Доход и затраты';

  @override
  String get reportsChartsGeneralMonthlyCostTrend => 'Затраты по месяцам';

  @override
  String get reportsChartsGeneralOdometerTrend => 'Динамика одометра';

  @override
  String get reportsChartsGeneralVehicleDistanceComparisonHours =>
      'Использование по автомобилям (часы)';

  @override
  String get reportsChartsGeneralVehicleDistanceComparisonKm =>
      'Пробег по автомобилям (км)';

  @override
  String get reportsChartsGeneralVehicleDistanceComparisonMi =>
      'Пробег по автомобилям (мили)';

  @override
  String get reportsChartsGeneralVehicleMoneyComparison =>
      'Расходы и доходы по автомобилям';

  @override
  String get reportsChartsIncomeDriverIncome => 'Доход по водителям';

  @override
  String get reportsChartsIncomeIncomeByCategory => 'Доходы по источникам';

  @override
  String get reportsChartsIncomeMonthlyIncomeTrend => 'Доходы по месяцам';

  @override
  String get reportsChartsIncomeTripEconomics => 'Доход рейса против выплаты';

  @override
  String get reportsChartsIncomeVehicleDistanceComparisonHours =>
      'Использование по автомобилям (часы)';

  @override
  String get reportsChartsIncomeVehicleDistanceComparisonKm =>
      'Пробег по автомобилям (км)';

  @override
  String get reportsChartsIncomeVehicleDistanceComparisonMi =>
      'Пробег по автомобилям (мили)';

  @override
  String get reportsChartsIncomeVehicleMoneyComparison =>
      'Расходы и доходы по автомобилям';

  @override
  String get reportsChartsMaintenanceVehicleDistanceComparisonHours =>
      'Использование по автомобилям (часы)';

  @override
  String get reportsChartsMaintenanceVehicleDistanceComparisonKm =>
      'Пробег по автомобилям (км)';

  @override
  String get reportsChartsMaintenanceVehicleDistanceComparisonMi =>
      'Пробег по автомобилям (мили)';

  @override
  String get reportsChartsMaintenanceVehicleMoneyComparison =>
      'Расходы и доходы по автомобилям';

  @override
  String get reportsChartsReadingIntervalTrend => 'Динамика интервалов';

  @override
  String get reportsChartsReadingReadingTrend => 'Динамика показаний';

  @override
  String get reportsChartsReadingReadingsPerMonth => 'Показаний в месяц';

  @override
  String get reportsChartsReadingVehicleDistanceComparisonHours =>
      'Использование по автомобилям (часы)';

  @override
  String get reportsChartsReadingVehicleDistanceComparisonKm =>
      'Пробег по автомобилям (км)';

  @override
  String get reportsChartsReadingVehicleDistanceComparisonMi =>
      'Пробег по автомобилям (мили)';

  @override
  String get reportsChartsReadingVehicleMoneyComparison =>
      'Расходы и доходы по автомобилям';

  @override
  String get reportsChartsRefuelingBatteryHealthTrend =>
      'Динамика состояния батареи';

  @override
  String get reportsChartsRefuelingChargingEfficiencyTrend =>
      'Динамика эффективности зарядки';

  @override
  String get reportsChartsRefuelingFuelEfficiencyTrend => 'Динамика расхода';

  @override
  String get reportsChartsRefuelingFuelPriceTrend => 'Динамика цены топлива';

  @override
  String get reportsChartsRefuelingFuelTypeDistribution =>
      'Объём по видам топлива';

  @override
  String get reportsChartsRefuelingGasStationUsage => 'Затраты по станциям';

  @override
  String get reportsChartsRefuelingHourlyCostTrend => 'Динамика стоимости часа';

  @override
  String get reportsChartsRefuelingMonthlyFuelCost => 'Затраты на топливо';

  @override
  String get reportsChartsRefuelingMonthlyFuelVolume => 'Объём по месяцам';

  @override
  String get reportsChartsRefuelingVehicleDistanceComparisonHours =>
      'Использование по автомобилям (часы)';

  @override
  String get reportsChartsRefuelingVehicleDistanceComparisonKm =>
      'Пробег по автомобилям (км)';

  @override
  String get reportsChartsRefuelingVehicleDistanceComparisonMi =>
      'Пробег по автомобилям (мили)';

  @override
  String get reportsChartsRefuelingVehicleMoneyComparison =>
      'Расходы и доходы по автомобилям';

  @override
  String get reportsChartsRouteDriverContribution => 'Доход по водителям';

  @override
  String get reportsChartsRouteMonthlyRouteDistance => 'Расстояние по месяцам';

  @override
  String get reportsChartsRouteMonthlyRouteIncomeVsPay =>
      'Доход и оплата водителю';

  @override
  String get reportsChartsRouteRouteTypeDistribution =>
      'Разбивка по типам маршрутов';

  @override
  String get reportsChartsRouteVehicleDistanceComparisonHours =>
      'Использование по автомобилям (часы)';

  @override
  String get reportsChartsRouteVehicleDistanceComparisonKm =>
      'Пробег по автомобилям (км)';

  @override
  String get reportsChartsRouteVehicleDistanceComparisonMi =>
      'Пробег по автомобилям (мили)';

  @override
  String get reportsChartsRouteVehicleMoneyComparison =>
      'Расходы и доходы по автомобилям';

  @override
  String get reportsChartsServiceCostByServiceType => 'Затраты по видам ТО';

  @override
  String get reportsChartsServiceMonthlyServiceCost => 'Затраты на ТО';

  @override
  String get reportsChartsServiceServiceKindSplit =>
      'Профилактика против ремонта';

  @override
  String get reportsChartsServiceVehicleDistanceComparisonHours =>
      'Использование по автомобилям (часы)';

  @override
  String get reportsChartsServiceVehicleDistanceComparisonKm =>
      'Пробег по автомобилям (км)';

  @override
  String get reportsChartsServiceVehicleDistanceComparisonMi =>
      'Пробег по автомобилям (мили)';

  @override
  String get reportsChartsServiceVehicleMoneyComparison =>
      'Расходы и доходы по автомобилям';

  @override
  String get reportsComparisonCost => 'Общие расходы';

  @override
  String get reportsComparisonHours => 'часы';

  @override
  String get reportsComparisonIncome => 'Общий доход';

  @override
  String get reportsComparisonKm => 'km';

  @override
  String get reportsComparisonMi => 'mi';

  @override
  String get reportsEmptyNoData => 'Нет данных за этот период';

  @override
  String get reportsExportFailed =>
      'Не удалось создать PDF. Повторите попытку.';

  @override
  String get reportsExportPreparing => 'Создание PDF…';

  @override
  String get reportsFiltersAllVehicles => 'Все автомобили';

  @override
  String reportsHeaderAllVehiclesSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count транспортного средства в парке',
      many: '$count транспортных средств в парке',
      few: '$count транспортных средства в парке',
      one: '$count транспортное средство в парке',
      zero: 'нет транспорта в парке',
    );
    return '$_temp0';
  }

  @override
  String get reportsHeaderChangeVehicle => 'Сменить транспорт';

  @override
  String get reportsHeaderShare => 'Поделиться отчётом';

  @override
  String get reportsKpiShowFullValue => 'Показывает точное значение';

  @override
  String get reportsPeriodAllTime => 'За всё время';

  @override
  String get reportsPeriodChange => 'Изменить период';

  @override
  String reportsPeriodCurrent(Object label) {
    return 'Текущий период: $label';
  }

  @override
  String reportsPeriodEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count записи',
      many: '$count записей',
      few: '$count записи',
      one: '$count запись',
      zero: 'нет записей',
    );
    return '$_temp0';
  }

  @override
  String get reportsPeriodTitle => 'Выберите период';

  @override
  String get reportsSeriesCost => 'Стоимость';

  @override
  String get reportsSeriesDriverPay => 'Оплата водителю';

  @override
  String get reportsSeriesExpense => 'Расходы';

  @override
  String get reportsSeriesFuelCost => 'Стоимость топлива';

  @override
  String get reportsSeriesFuelVolume => 'Объём';

  @override
  String get reportsSeriesIncome => 'Доход';

  @override
  String get reportsSeriesReadings => 'Показания';

  @override
  String get reportsSeriesRouteDistance => 'Расстояние';

  @override
  String get reportsSeriesRouteIncome => 'Доход за рейс';

  @override
  String get reportsSeriesServiceCost => 'Стоимость ТО';

  @override
  String get reportsSlicesCorrective => 'Ремонт';

  @override
  String get reportsSlicesExpense => 'Расходы';

  @override
  String get reportsSlicesFreight => 'Грузоперевозка';

  @override
  String get reportsSlicesFuel => 'Топливо';

  @override
  String get reportsSlicesPreventive => 'Профилактика';

  @override
  String get reportsSlicesService => 'Обслуживание';

  @override
  String get reportsSlicesTrip => 'Поездка';

  @override
  String get reportsSlicesUnattributedDriver => 'Не назначен';

  @override
  String get reportsSlicesUnspecifiedService => 'Не указано';

  @override
  String get reportsTabsExpense => 'Расходы';

  @override
  String get reportsTabsGeneral => 'Обзор';

  @override
  String get reportsTabsIncome => 'Доходы';

  @override
  String get reportsTabsMaintenance => 'Графики ТО';

  @override
  String get reportsTabsReading => 'Показания';

  @override
  String get reportsTabsRefueling => 'Заправки';

  @override
  String get reportsTabsRoute => 'Маршруты';

  @override
  String get reportsTabsService => 'Обслуживание';

  @override
  String get reportsTitle => 'Отчёты';

  @override
  String get reportsUnitsPerKm => 'км';

  @override
  String get reportsUnitsPerMile => 'миль';

  @override
  String get reportsVehicleUnnamed => 'Без названия';

  @override
  String get reportsWidgetsExpenseExpensePerDay => 'В день';

  @override
  String get reportsWidgetsExpenseExpensePerKm => 'За км';

  @override
  String get reportsWidgetsExpenseExpenseTotal => 'Всего расходов';

  @override
  String get reportsWidgetsGeneralAvgCostPerDistance => 'Средняя цена за км';

  @override
  String get reportsWidgetsGeneralBalance => 'Баланс';

  @override
  String get reportsWidgetsGeneralCostTotal => 'Общие затраты';

  @override
  String get reportsWidgetsGeneralDistanceTotal => 'Общее расстояние';

  @override
  String get reportsWidgetsGeneralExpenseTotal => 'Всего расходов';

  @override
  String get reportsWidgetsGeneralIncomeTotal => 'Всего доходов';

  @override
  String get reportsWidgetsIncomeIncomePerDay => 'В день';

  @override
  String get reportsWidgetsIncomeIncomePerTrip => 'Доход за рейс';

  @override
  String get reportsWidgetsIncomeIncomeTotal => 'Всего доходов';

  @override
  String get reportsWidgetsIncomeNetAfterCosts => 'Итого после затрат';

  @override
  String get reportsWidgetsMaintenanceAverageMaintenanceInterval =>
      'Средний интервал ТО';

  @override
  String get reportsWidgetsMaintenanceOverdueServices => 'Просроченные ТО';

  @override
  String get reportsWidgetsMaintenanceUpcomingServices => 'Предстоящие ТО';

  @override
  String get reportsWidgetsReadingAvgIntervalDays => 'Средний интервал';

  @override
  String get reportsWidgetsReadingChangeVsPrevious => 'Изменение с прошлого';

  @override
  String get reportsWidgetsReadingDistancePerInterval =>
      'Расстояние / показание';

  @override
  String get reportsWidgetsReadingLatestReading => 'Последнее показание';

  @override
  String get reportsWidgetsReadingMaxReading => 'Максимальное';

  @override
  String get reportsWidgetsReadingMinReading => 'Минимальное';

  @override
  String get reportsWidgetsReadingReadingCount => 'Показания';

  @override
  String get reportsWidgetsRefuelingAvgChargingEfficiency =>
      'Средняя эффективность зарядки';

  @override
  String get reportsWidgetsRefuelingAvgDaysBetweenRefuels =>
      'Среднее дней / заправка';

  @override
  String get reportsWidgetsRefuelingAvgDistanceBetweenRefuels =>
      'Среднее расстояние / заправка';

  @override
  String get reportsWidgetsRefuelingAvgEfficiency => 'Средний расход';

  @override
  String get reportsWidgetsRefuelingAvgElectricConsumption =>
      'Средний расход электричества (оценка)';

  @override
  String get reportsWidgetsRefuelingAvgFuelPrice => 'Средняя цена';

  @override
  String get reportsWidgetsRefuelingBatteryBaselineKwh => 'Исходная ёмкость';

  @override
  String get reportsWidgetsRefuelingBatteryLatestKwh => 'Текущая ёмкость';

  @override
  String get reportsWidgetsRefuelingBatteryLossPercent => 'Износ батареи';

  @override
  String get reportsWidgetsRefuelingBestEfficiency => 'Лучший расход';

  @override
  String get reportsWidgetsRefuelingBestElectricConsumption =>
      'Минимальный расход электричества (оценка)';

  @override
  String get reportsWidgetsRefuelingChargingCostPerKwh =>
      'Средняя цена за кВт·ч';

  @override
  String get reportsWidgetsRefuelingCostPerHour => 'Стоимость часа';

  @override
  String get reportsWidgetsRefuelingEstimatedRemainingRange =>
      'Остаточный запас хода';

  @override
  String get reportsWidgetsRefuelingFuelCostTotal => 'Всего за топливо';

  @override
  String get reportsWidgetsRefuelingFuelVolumeTotal => 'Общий объём';

  @override
  String get reportsWidgetsRefuelingHighestFuelPrice => 'Максимальная цена';

  @override
  String get reportsWidgetsRefuelingHomeChargingRate => 'Цена домашней зарядки';

  @override
  String get reportsWidgetsRefuelingHomeChargingSpend =>
      'Расход домашней зарядки';

  @override
  String get reportsWidgetsRefuelingHoursTracked => 'Отработано часов';

  @override
  String get reportsWidgetsRefuelingIncomePerHour => 'Доход в час';

  @override
  String get reportsWidgetsRefuelingLastElectricConsumption =>
      'Последний расход электричества (оценка)';

  @override
  String get reportsWidgetsRefuelingLowestFuelPrice => 'Минимальная цена';

  @override
  String get reportsWidgetsRefuelingMonthlyFuelProjection =>
      'Средняя цена за месяц';

  @override
  String get reportsWidgetsRefuelingPublicChargingRate =>
      'Цена публичной зарядки';

  @override
  String get reportsWidgetsRefuelingPublicChargingSpend =>
      'Расход публичной зарядки';

  @override
  String get reportsWidgetsRefuelingRefuelCount => 'Заправки';

  @override
  String get reportsWidgetsRefuelingTotalEnergyKwh => 'Всего энергии';

  @override
  String get reportsWidgetsRefuelingWorstEfficiency => 'Худший расход';

  @override
  String get reportsWidgetsRefuelingWorstElectricConsumption =>
      'Максимальный расход электричества (оценка)';

  @override
  String get reportsWidgetsRouteAvgDistancePerRoute =>
      'Среднее расстояние / рейс';

  @override
  String get reportsWidgetsRouteRouteCostPerDistance => 'Затраты / км';

  @override
  String get reportsWidgetsRouteRouteCount => 'Маршруты';

  @override
  String get reportsWidgetsRouteRouteDistanceTotal => 'Общее расстояние';

  @override
  String get reportsWidgetsRouteRouteDriverPayTotal =>
      'Всего выплачено водителям';

  @override
  String get reportsWidgetsRouteRouteIncomePerDistance => 'Доход / км';

  @override
  String get reportsWidgetsRouteRouteIncomeTotal => 'Всего доходов';

  @override
  String get reportsWidgetsRouteRouteNetTotal => 'Итог';

  @override
  String get reportsWidgetsServiceCorrectiveCost => 'Ремонт';

  @override
  String get reportsWidgetsServiceCorrectiveCount => 'Ремонтов';

  @override
  String get reportsWidgetsServicePreventiveCost => 'Профилактика';

  @override
  String get reportsWidgetsServicePreventiveCount => 'Профилактических работ';

  @override
  String get reportsWidgetsServiceServiceCostPerDay => 'В день';

  @override
  String get reportsWidgetsServiceServiceCostTotal => 'Всего за ТО';

  @override
  String get schedulesDashboardCompletedThisMonth => 'Выполнено в этом месяце';

  @override
  String get schedulesDashboardDueSoon => 'Скоро срок';

  @override
  String get schedulesDashboardNoSchedules => 'Планов обслуживания пока нет';

  @override
  String get schedulesDashboardOverdue => 'Просрочено';

  @override
  String get schedulesDashboardScopeHint =>
      'Только плановое обслуживание. Проверки безопасности и другие напоминания показаны в разделе состояния автомобиля.';

  @override
  String get schedulesDashboardTitle => 'Графики обслуживания';

  @override
  String get schedulesFormAddSchedule => 'Добавить график';

  @override
  String get schedulesFormAddVehicle => 'Добавить автомобиль';

  @override
  String get schedulesFormCategory => 'Категория';

  @override
  String get schedulesFormCategoryPlaceholder => 'например, Двигатель';

  @override
  String get schedulesFormClearLastServiceDate =>
      'Очистить дату последнего обслуживания';

  @override
  String schedulesFormDistanceInterval(Object unit) {
    return 'Интервал по пробегу ($unit)';
  }

  @override
  String get schedulesFormDistanceIntervalPlaceholder => 'например, 10000';

  @override
  String get schedulesFormEdit => 'Изменить график';

  @override
  String get schedulesFormIntervalHint =>
      'Укажите хотя бы один интервал — наступит тот, который закончится раньше.';

  @override
  String schedulesFormLastDistance(Object unit) {
    return 'Последний пробег ($unit)';
  }

  @override
  String get schedulesFormLastDistancePlaceholder => 'например, 150000';

  @override
  String get schedulesFormLastServiceDate => 'Дата последнего обслуживания';

  @override
  String get schedulesFormLastServiceDateHint =>
      'Оставьте пустым, чтобы отсчитывать интервал от сегодня.';

  @override
  String get schedulesFormMarkServiced => 'Отметить выполненным';

  @override
  String get schedulesFormMarkServicedHint =>
      'Записывает обслуживание от сегодняшнего дня и перезапускает оба интервала.';

  @override
  String schedulesFormMarkServicedMessage(Object name) {
    return 'Отметить «$name» выполненным сегодня? Оба интервала перезапускаются от сегодня.';
  }

  @override
  String schedulesFormMarkServicedOdometer(Object unit) {
    return 'Одометр ($unit)';
  }

  @override
  String get schedulesFormMarkServicedOdometerHint =>
      'Оставьте пустым, чтобы сохранить последний записанный пробег.';

  @override
  String get schedulesFormMarkServicedTitle => 'Отметить выполненным';

  @override
  String schedulesFormMarkedServiced(Object name) {
    return '«$name» отмечено выполненным';
  }

  @override
  String get schedulesFormName => 'Обслуживание';

  @override
  String get schedulesFormNamePlaceholder => 'например, Замена масла';

  @override
  String get schedulesFormNew => 'Новый график';

  @override
  String get schedulesFormNoTrigger =>
      'Укажите интервал по пробегу или по времени, чтобы график мог наступить.';

  @override
  String get schedulesFormNotes => 'Заметки';

  @override
  String get schedulesFormNotesPlaceholder => 'Дополнительные заметки…';

  @override
  String get schedulesFormSaveChanges => 'Сохранить изменения';

  @override
  String get schedulesFormSaving => 'Сохранение…';

  @override
  String get schedulesFormTemplate => 'Шаблон';

  @override
  String get schedulesFormTemplateHint =>
      'Выберите шаблон, чтобы подставить интервалы, или выберите «Другой».';

  @override
  String get schedulesFormTimeIntervalDays => 'Интервал по времени (дни)';

  @override
  String get schedulesFormTimeIntervalPlaceholder => 'например, 180';

  @override
  String get schedulesFormVehicle => 'Автомобиль';

  @override
  String get schedulesListAllVehicles => 'Все автомобили';

  @override
  String get schedulesListCompletedThisMonth => 'Выполнено в этом месяце';

  @override
  String schedulesListDeleteMessage(Object name) {
    return 'Удалить «$name»? Это действие нельзя отменить.';
  }

  @override
  String get schedulesListDeleteTitle => 'Удалить график';

  @override
  String schedulesListDueInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'через $count дней',
      many: 'через $count дней',
      few: 'через $count дней',
      one: 'через $count день',
    );
    return '$_temp0';
  }

  @override
  String get schedulesListDueNow => 'Срок наступил';

  @override
  String get schedulesListDueSoon => 'Скоро срок';

  @override
  String get schedulesListEmptyHint =>
      'Нажмите «Добавить график», чтобы запланировать первое периодическое обслуживание.';

  @override
  String get schedulesListEmptyTitle => 'Графиков обслуживания пока нет';

  @override
  String get schedulesListEntryHint => 'Повторяющиеся планы обслуживания';

  @override
  String schedulesListEveryDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'каждые $count дней',
      many: 'каждые $count дней',
      few: 'каждые $count дней',
      one: 'каждый $count день',
    );
    return '$_temp0';
  }

  @override
  String schedulesListEveryKm(Object distance) {
    return 'каждые $distance';
  }

  @override
  String get schedulesListInterval => 'Интервал';

  @override
  String schedulesListLastService(Object date) {
    return 'Последний $date';
  }

  @override
  String get schedulesListNextDue => 'Следующий срок';

  @override
  String schedulesListNextDueDate(Object date) {
    return '$date';
  }

  @override
  String schedulesListNextDueDateAt(Object date, Object distance) {
    return '$date ($distance)';
  }

  @override
  String schedulesListNextDueDistance(Object distance) {
    return '$distance';
  }

  @override
  String get schedulesListNoVehiclesHint =>
      'Добавьте автомобиль в гараже, чтобы планировать его обслуживание.';

  @override
  String get schedulesListNoVehiclesTitle => 'Пока нет автомобилей';

  @override
  String get schedulesListOverdue => 'Просрочено';

  @override
  String get schedulesStatusDueSoon => 'Скоро срок';

  @override
  String get schedulesStatusNormal => 'В норме';

  @override
  String get schedulesStatusOverdue => 'Просрочено';

  @override
  String get schedulesTemplatesAirFilter => 'Воздушный фильтр';

  @override
  String get schedulesTemplatesBattery => 'Аккумулятор';

  @override
  String get schedulesTemplatesBrakeFluid => 'Тормозная жидкость';

  @override
  String get schedulesTemplatesBrakePads => 'Тормозные колодки';

  @override
  String get schedulesTemplatesCabinFilter => 'Салонный фильтр';

  @override
  String get schedulesTemplatesCoolant => 'Охлаждающая жидкость';

  @override
  String get schedulesTemplatesCustom => 'Другое';

  @override
  String get schedulesTemplatesFuelFilter => 'Топливный фильтр';

  @override
  String get schedulesTemplatesOilChange => 'Замена масла';

  @override
  String get schedulesTemplatesSparkPlugs => 'Свечи зажигания';

  @override
  String get schedulesTemplatesTimingBelt => 'Цепь ГРМ';

  @override
  String get schedulesTemplatesTireReplacement => 'Замена шин';

  @override
  String get schedulesTemplatesTireRotation => 'Ротация шин';

  @override
  String get schedulesTemplatesTransmissionOil => 'Масло в коробке передач';

  @override
  String get schedulesTitle => 'Графики обслуживания';

  @override
  String get settingsAbout => 'О приложении';

  @override
  String get settingsAdsAdvertisement => 'Реклама';

  @override
  String get settingsAdsPrivacyOptions =>
      'Настройки конфиденциальности рекламы';

  @override
  String get settingsClose => 'Закрыть';

  @override
  String get settingsCurrencyAddCustom => 'Добавить свою валюту';

  @override
  String get settingsCurrencyCode => 'Код';

  @override
  String get settingsCurrencyCodePlaceholder => 'например, RUB';

  @override
  String get settingsCurrencyCodeRequired => 'Введите код валюты.';

  @override
  String get settingsCurrencyCustom => 'Своя';

  @override
  String get settingsCurrencyEditCustom => 'Изменить свою валюту';

  @override
  String get settingsCurrencyLabel => 'Валюта';

  @override
  String get settingsCurrencySymbol => 'Символ';

  @override
  String get settingsCurrencySymbolPlaceholder => 'например, ₽';

  @override
  String get settingsCurrencySymbolRequired => 'Введите символ валюты.';

  @override
  String get settingsCurrencyTitle => 'Валюта';

  @override
  String get settingsData => 'Данные';

  @override
  String get settingsDateFormatLabel => 'Формат даты';

  @override
  String get settingsDateFormatTitle => 'Формат даты';

  @override
  String get settingsDecimalsDisplayDigits => 'Показывать копейки';

  @override
  String get settingsDecimalsDisplayDigitsHint => 'Показывать копейки в суммах';

  @override
  String get settingsDecimalsThreeDigits => 'Три знака после запятой';

  @override
  String get settingsDecimalsThreeDigitsHint =>
      'Цены на топливо с тремя знаками';

  @override
  String get settingsDisabled => 'Выключено';

  @override
  String get settingsEfficiencyLabel => 'Расход топлива';

  @override
  String get settingsEfficiencyTitle => 'Расход топлива';

  @override
  String get settingsEnabled => 'Включено';

  @override
  String settingsExample(Object example) {
    return 'Пример: $example';
  }

  @override
  String get settingsExampleTitle => 'Пример';

  @override
  String get settingsFillUnitsGallonImperial => 'Английский галлон';

  @override
  String get settingsFillUnitsGallonUs => 'Галлон США';

  @override
  String get settingsFillUnitsGge => 'GGE';

  @override
  String get settingsFillUnitsKg => 'Вес (кг)';

  @override
  String get settingsFillUnitsLabel => 'Единицы заправки';

  @override
  String get settingsFillUnitsLiter => 'Литр';

  @override
  String get settingsFillUnitsM3 => 'Кубометр (м³)';

  @override
  String get settingsFillUnitsTitle => 'Единицы заправки';

  @override
  String get settingsFormats => 'Форматы';

  @override
  String get settingsGeneral => 'Общие';

  @override
  String get settingsLanguageArabic => 'Арабский';

  @override
  String get settingsLanguageDescription =>
      'Применяется сразу. Направление интерфейса следует за языком.';

  @override
  String get settingsLanguageEnglish => 'Английский';

  @override
  String get settingsLanguageLabel => 'Язык';

  @override
  String get settingsLanguageRestartNote =>
      'Переключение на арабский или с него также зеркалит интерфейс; полностью применяется после перезапуска.';

  @override
  String get settingsLanguageRussian => 'Русский';

  @override
  String get settingsLanguageSelect => 'Выберите язык';

  @override
  String get settingsLanguageTitle => 'Язык';

  @override
  String get settingsManage => 'Управление';

  @override
  String get settingsMore => 'Ещё';

  @override
  String get settingsOdometerDefault => 'По умолчанию';

  @override
  String get settingsOdometerHint =>
      'Единица одометра сохраняется для каждого авто. Меняйте её внутри карточки авто.';

  @override
  String get settingsOdometerLabel => 'Одометр';

  @override
  String get settingsProActive => 'Pro активен';

  @override
  String get settingsProAnnual => 'Год';

  @override
  String get settingsProError =>
      'Не удалось загрузить покупки. Проверьте соединение и повторите попытку.';

  @override
  String get settingsProFeatures =>
      'Без рекламы · Неограниченное число автомобилей и машин · Импорт и экспорт данных';

  @override
  String get settingsProFreeLimit =>
      'Бесплатная версия включает один автомобиль или машину. Существующие записи остаются доступны.';

  @override
  String get settingsProLoading => 'Загрузка покупок';

  @override
  String get settingsProManage => 'Управление подпиской';

  @override
  String get settingsProMonthly => 'Месяц';

  @override
  String get settingsProNothingToRestore =>
      'Для этого аккаунта Google Play активная подписка Pro не найдена.';

  @override
  String get settingsProPrivacy => 'Политика конфиденциальности';

  @override
  String get settingsProRenewal =>
      'Подписка продлевается автоматически, если не отменена в Google Play. Отменить можно в любое время; доступ сохранится до конца оплаченного периода. Цена и период указаны выше и подтверждаются Google Play перед покупкой.';

  @override
  String get settingsProRestore => 'Восстановить покупки';

  @override
  String get settingsProRestored => 'Покупки восстановлены. Pro активен.';

  @override
  String get settingsProRetry => 'Повторить';

  @override
  String get settingsProSubscribe => 'Подписаться';

  @override
  String get settingsProUnavailable =>
      'Планы пока недоступны. Попробуйте позже.';

  @override
  String get settingsProUpgrade => 'Перейти на Pro';

  @override
  String get settingsProWeekly => 'Неделя';

  @override
  String get settingsReminders => 'Напоминания';

  @override
  String settingsRemindersSectionAdvanceHint(Object value, Object unit) {
    return 'Показывать напоминания за $value $unit до срока.';
  }

  @override
  String settingsRemindersSectionAdvanceNotice(Object unit) {
    return 'Предупреждать заранее ($unit)';
  }

  @override
  String get settingsRemindersSectionAdvancePlaceholder => 'например, 500';

  @override
  String get settingsRemindersSectionBestTime => 'Время уведомлений';

  @override
  String get settingsRemindersSectionBestTimeHint =>
      'Уведомления отправляются в это время (24-часовой формат).';

  @override
  String get settingsRemindersSectionGasStation => 'Напоминания об АЗС';

  @override
  String get settingsRemindersSectionGasStationHint =>
      'Сохраняет ваше предпочтение для уведомлений об АЗС. Поиск ближайших АЗС и уведомления о них пока недоступны.';

  @override
  String get settingsRemindersSectionRefueling => 'Напоминания о заправке';

  @override
  String settingsRemindersSectionRefuelingBody(Object vehicle, Object days) {
    return 'Для $vehicle нет записей о заправке за $days дней. Если вы заправлялись, добавьте запись.';
  }

  @override
  String get settingsRemindersSectionRefuelingHint =>
      'Напоминает записать заправку после 7 дней без записей в выбранное время уведомлений.';

  @override
  String get settingsRemindersSectionRefuelingTitle => 'Пора записать заправку';

  @override
  String get settingsRemindersSectionTirePressure =>
      'Напоминания о давлении в шинах';

  @override
  String get settingsRowsAboutMessage =>
      'Учитывайте топливо, расходы и обслуживание ваших автомобилей.';

  @override
  String get settingsRowsAboutVehico => 'О myMovo';

  @override
  String get settingsRowsAppAssets => 'Справочники';

  @override
  String get settingsRowsAppAssetsHint => 'Списки, используемые при записи';

  @override
  String get settingsRowsChecklists => 'Чек-листы';

  @override
  String get settingsRowsChecklistsHint => 'Шаблоны и заполненные чек-листы';

  @override
  String get settingsRowsExportData => 'Резервная копия и восстановление';

  @override
  String get settingsRowsExportDataHint =>
      'Сохраните или восстановите всё в одном файле';

  @override
  String get settingsRowsFleetAnalytics => 'Аналитика по автопарку';

  @override
  String get settingsRowsFleetAnalyticsHint =>
      'Зарядка, аккумулятор, моточас и отчёты по водителям';

  @override
  String get settingsRowsLinkCopied =>
      'Ссылка скопирована. Вставьте её в сообщение.';

  @override
  String get settingsRowsManageCars => 'Мои автомобили';

  @override
  String get settingsRowsManageCarsHint => 'Добавление, изменение и удаление';

  @override
  String get settingsRowsReminderSettings => 'Настройки напоминаний';

  @override
  String get settingsRowsReminderSettingsHint => 'Интервалы и уведомления';

  @override
  String get settingsRowsServiceHistory => 'История обслуживания';

  @override
  String get settingsRowsServiceHistoryHint => 'Записи о техобслуживании';

  @override
  String get settingsRowsSettings => 'Настройки';

  @override
  String get settingsRowsSettingsHint => 'Форматы, единицы и напоминания';

  @override
  String get settingsRowsShareApp => 'Поделиться приложением';

  @override
  String get settingsRowsShareAppHint => 'Расскажите друзьям о myMovo';

  @override
  String get settingsRowsShareFailed =>
      'Не удалось поделиться. Повторите попытку.';

  @override
  String get settingsRowsShareMessage => 'Следите за автомобилем с myMovo.';

  @override
  String settingsRowsVersion(Object version) {
    return 'Версия $version';
  }

  @override
  String get settingsThemeAuto => 'Авто';

  @override
  String get settingsThemeDark => 'Тёмная';

  @override
  String get settingsThemeLabel => 'Тема';

  @override
  String get settingsThemeLight => 'Светлая';

  @override
  String get settingsTitle => 'Настройки';

  @override
  String get settingsUnits => 'Единицы';

  @override
  String get settingsVehicle => 'Автомобиль';

  @override
  String get vehiclesAddCar => 'Добавить авто';

  @override
  String get vehiclesAddVehicle => 'Новый автомобиль';

  @override
  String get vehiclesCars => 'Автомобили';

  @override
  String get vehiclesDashboardAllCaughtUp => 'Всё в порядке';

  @override
  String get vehiclesDashboardAllNormal => 'Напоминания в порядке';

  @override
  String get vehiclesDashboardAway => 'осталось';

  @override
  String get vehiclesDashboardChargeReadingsNeeded =>
      'Нужны две зарядки с показаниями одометра';

  @override
  String get vehiclesDashboardChargingConsumption => 'Расход зарядки';

  @override
  String get vehiclesDashboardChargingEstimate =>
      'Оценка · включает потери зарядки и весь пробег';

  @override
  String get vehiclesDashboardChecklistHint =>
      'Перед поездкой, на заправке и т.д.';

  @override
  String vehiclesDashboardChecklists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Чек-листов ($count)',
      many: 'Чек-листов ($count)',
      few: 'Чек-листа ($count)',
      one: 'Чек-лист ($count)',
    );
    return '$_temp0';
  }

  @override
  String vehiclesDashboardDueOn(Object date) {
    return 'Срок $date';
  }

  @override
  String vehiclesDashboardDueSoon(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count напоминаний скоро',
      many: '$count напоминаний скоро',
      few: '$count напоминаний скоро',
      one: '$count напоминание скоро',
    );
    return '$_temp0';
  }

  @override
  String get vehiclesDashboardEfficiency => 'Расход';

  @override
  String get vehiclesDashboardEfficiencyEstimate => 'Оценка между заправками';

  @override
  String get vehiclesDashboardEfficiencyMissing =>
      'Нужны два показания с топливом или энергией';

  @override
  String get vehiclesDashboardFiltered => 'с фильтром';

  @override
  String get vehiclesDashboardFirstFillUp => 'Запишите первую заправку';

  @override
  String get vehiclesDashboardFullTankInterval => 'Между полными заправками';

  @override
  String get vehiclesDashboardFullTanksNeeded =>
      'Нужны две полные заправки с показаниями одометра';

  @override
  String get vehiclesDashboardHybridFuel => 'Расход топлива';

  @override
  String vehiclesDashboardInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'через $count дня',
      many: 'через $count дней',
      few: 'через $count дня',
      one: 'через $count день',
    );
    return '$_temp0';
  }

  @override
  String get vehiclesDashboardIncludesElectric =>
      'Включает езду на электричестве';

  @override
  String get vehiclesDashboardLastReading => 'Последнее известное показание';

  @override
  String get vehiclesDashboardLastTank => 'последний бак';

  @override
  String get vehiclesDashboardLogFuel => 'Заправить';

  @override
  String get vehiclesDashboardMarkAsDone => 'Отметить выполненным';

  @override
  String get vehiclesDashboardNextRefueling => 'Следующая заправка';

  @override
  String get vehiclesDashboardNextService => 'Следующее ТО';

  @override
  String get vehiclesDashboardNoActivity => 'Пока нет активности';

  @override
  String get vehiclesDashboardNoActivityHint =>
      'Запишите первую заправку, чтобы увидеть её здесь.';

  @override
  String get vehiclesDashboardOdometer => 'Одометр';

  @override
  String vehiclesDashboardOverdue(Object due) {
    return 'Просрочено · $due';
  }

  @override
  String vehiclesDashboardOverdueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count просроченных напоминаний',
      many: '$count просроченных напоминаний',
      few: '$count просроченных напоминаний',
      one: '$count просроченное напоминание',
    );
    return '$_temp0';
  }

  @override
  String get vehiclesDashboardRecentActivity => 'Последняя активность';

  @override
  String vehiclesDashboardRefuelBy(Object date) {
    return 'Следующая заправка $date';
  }

  @override
  String get vehiclesDashboardReminders => 'Напоминания';

  @override
  String vehiclesDashboardResults(int count) {
    return 'Результаты ($count)';
  }

  @override
  String get vehiclesDashboardSpend => 'Расходы';

  @override
  String get vehiclesDashboardStartChecklist => 'Начать чек-лист';

  @override
  String get vehiclesDashboardThisMonth => 'в этом месяце';

  @override
  String get vehiclesDashboardToNextFill => 'до следующей заправки';

  @override
  String get vehiclesDashboardToday => 'Сегодня';

  @override
  String get vehiclesDashboardVehicleHealth => 'Состояние авто';

  @override
  String get vehiclesDashboardViewAll => 'Все';

  @override
  String get vehiclesDashboardVsAvg => 'к среднему';

  @override
  String get vehiclesDashboardVsLastMonth => 'к прошлому месяцу';

  @override
  String get vehiclesDashboardYesterday => 'Вчера';

  @override
  String get vehiclesDeleteAllRecords => 'Удалить автомобиль и записи';

  @override
  String get vehiclesDeleteConfirmAgain =>
      'У автомобиля есть сохранённые записи';

  @override
  String get vehiclesDeleteFailed =>
      'Не удалось удалить автомобиль. Повторите попытку.';

  @override
  String vehiclesDeleteFirstPrompt(Object name) {
    return 'Удалить «$name»? Автомобиль и связанные данные будут удалены навсегда.';
  }

  @override
  String get vehiclesDeleteIrreversible =>
      'Это действие нельзя отменить. Нажмите «Отмена», чтобы сохранить данные.';

  @override
  String get vehiclesDeleteVehicle => 'Удалить автомобиль';

  @override
  String vehiclesDeleteVehicleMessage(Object name) {
    return 'Удалить «$name»? Все записи о заправках и расходах тоже будут удалены.';
  }

  @override
  String vehiclesDeleteWithRecords(Object name, int count) {
    return 'У «$name» $count сохранённых записей, включая журналы, напоминания, страховки и графики ТО. Удалить автомобиль и эти записи?';
  }

  @override
  String get vehiclesDetailActive => 'Активен';

  @override
  String get vehiclesDetailAdblueSystem => 'Система AdBlue / DEF';

  @override
  String get vehiclesDetailAdded => 'Добавлен';

  @override
  String get vehiclesDetailDelete => 'Удалить';

  @override
  String get vehiclesDetailEdit => 'Изменить';

  @override
  String get vehiclesDetailFuelType => 'Топливо';

  @override
  String get vehiclesDetailGarage => 'Гараж';

  @override
  String get vehiclesDetailMake => 'Марка';

  @override
  String get vehiclesDetailModel => 'Модель';

  @override
  String get vehiclesDetailOdometer => 'Одометр';

  @override
  String get vehiclesDetailPlate => 'Номер';

  @override
  String get vehiclesDetailYear => 'Год';

  @override
  String get vehiclesDropdownAddCar => 'Добавить авто';

  @override
  String get vehiclesDropdownGoToGarage => 'Перейти в гараж';

  @override
  String get vehiclesDropdownNoPlate => 'Без номера';

  @override
  String get vehiclesDropdownSearchCars => 'Поиск авто…';

  @override
  String get vehiclesDropdownSelectVehicle => 'Выбрать автомобиль';

  @override
  String get vehiclesDropdownYourCars => 'Ваши автомобили';

  @override
  String get vehiclesEditVehicle => 'Изменить автомобиль';

  @override
  String get vehiclesEmptyGarageDescription =>
      'Добавьте первый автомобиль, чтобы учитывать топливо, расходы и сервис.';

  @override
  String get vehiclesEmptyGarageTitle => 'Добавьте первый автомобиль в myMovo.';

  @override
  String get vehiclesFirstVehicleAction => 'Добавить автомобиль';

  @override
  String get vehiclesFirstVehicleHint =>
      'Начните учитывать топливо, расходы и обслуживание в myMovo.';

  @override
  String get vehiclesFirstVehicleTitle => 'Добавьте первый автомобиль';

  @override
  String get vehiclesFormAdblueHint =>
      'Проверка уровня каждые 3 записи или 30 дней. Интервал можно изменить в напоминаниях.';

  @override
  String get vehiclesFormAdblueNo => 'Нет';

  @override
  String get vehiclesFormAdblueQuestion =>
      'Есть ли в автомобиле система AdBlue/DEF?';

  @override
  String get vehiclesFormAdblueYes => 'Да, есть';

  @override
  String get vehiclesFormAddPhoto => 'Добавить фото';

  @override
  String get vehiclesFormAddVehicle => 'Добавить автомобиль';

  @override
  String get vehiclesFormCamera => 'Камера';

  @override
  String get vehiclesFormChangePhoto => 'Сменить фото';

  @override
  String get vehiclesFormCouldNotSavePhoto =>
      'Не удалось сохранить изображение. Попробуйте другое.';

  @override
  String get vehiclesFormFuelType => 'Тип топлива';

  @override
  String get vehiclesFormFuelTypeRequired =>
      'Выберите тип топлива перед сохранением автомобиля.';

  @override
  String get vehiclesFormInitialReadingHint =>
      'Начальное показание — обновляется автоматически с последней записью';

  @override
  String get vehiclesFormLibrary => 'Галерея';

  @override
  String get vehiclesFormLockedOdometer =>
      'Заблокировано — пробег ведётся по записям. Добавьте показание или измените запись.';

  @override
  String get vehiclesFormMake => 'Марка';

  @override
  String get vehiclesFormMakePlaceholder => 'например, Toyota';

  @override
  String get vehiclesFormMakeRequired => 'Марка обязательна.';

  @override
  String get vehiclesFormModel => 'Модель';

  @override
  String get vehiclesFormModelPlaceholder => 'например, Corolla';

  @override
  String get vehiclesFormModelRequired => 'Модель обязательна.';

  @override
  String get vehiclesFormName => 'Название (необязательно)';

  @override
  String get vehiclesFormNamePlaceholder => 'например, Моя повседневная';

  @override
  String vehiclesFormOdometer(Object unit) {
    return 'Одометр ($unit)';
  }

  @override
  String get vehiclesFormOdometerPlaceholder => 'например, 45000';

  @override
  String get vehiclesFormOdometerUnit => 'Единица одометра';

  @override
  String get vehiclesFormPhotoCameraAccess =>
      'Нужен доступ к камере, чтобы сфотографировать автомобиль.';

  @override
  String get vehiclesFormPhotoLibraryAccess =>
      'Нужен доступ к фото, чтобы добавить фото автомобиля.';

  @override
  String get vehiclesFormPlate => 'Номер';

  @override
  String get vehiclesFormPlatePlaceholder => 'например, А123БВ';

  @override
  String get vehiclesFormPluginHybrid => 'Подключаемый гибрид';

  @override
  String get vehiclesFormPluginHybridHint => 'Можно заряжать от электричества';

  @override
  String get vehiclesFormRemovePhoto => 'Удалить фото';

  @override
  String get vehiclesFormSaveChanges => 'Сохранить изменения';

  @override
  String get vehiclesFormUnitHrs => 'ч';

  @override
  String get vehiclesFormUnitKm => 'км';

  @override
  String get vehiclesFormUnitMi => 'миль';

  @override
  String get vehiclesFormVehicleType => 'Тип транспорта';

  @override
  String get vehiclesFormYear => 'Год';

  @override
  String get vehiclesFormYearPlaceholder => 'например, 2020';

  @override
  String get vehiclesFuelTypeOptionCNG => 'Метан (CNG)';

  @override
  String get vehiclesFuelTypeOptionDEF => 'DEF';

  @override
  String get vehiclesFuelTypeOptionDiesel => 'Дизель';

  @override
  String get vehiclesFuelTypeOptionElectric => 'Электричество';

  @override
  String get vehiclesFuelTypeOptionGasoline => 'Бензин';

  @override
  String get vehiclesFuelTypeOptionHybrid => 'Гибрид';

  @override
  String get vehiclesFuelTypeOptionHybridDiesel => 'Гибрид (дизель)';

  @override
  String get vehiclesFuelTypeOptionHybridGasoline => 'Гибрид (бензин)';

  @override
  String get vehiclesFuelTypeOptionHydrogen => 'Водород';

  @override
  String get vehiclesFuelTypeOptionLPG => 'Газ (LPG)';

  @override
  String get vehiclesGarage => 'Гараж';

  @override
  String get vehiclesGarageActionsView => 'Просмотр';

  @override
  String get vehiclesGarageLoadFailed =>
      'Не удалось загрузить гараж. Попробуйте ещё раз.';

  @override
  String get vehiclesInactiveLoggingEnable => 'Активировать';

  @override
  String vehiclesInactiveLoggingMessage(Object name) {
    return '$name неактивен. Активируйте автомобиль, чтобы продолжить, или закройте без сохранения.';
  }

  @override
  String get vehiclesInactiveLoggingMissing =>
      'Этот автомобиль больше не существует. Закройте форму и выберите другой автомобиль.';

  @override
  String get vehiclesInactiveLoggingTitle => 'Автомобиль неактивен';

  @override
  String get vehiclesNoCarsDescription =>
      'Добавьте первый автомобиль, чтобы начать учёт.';

  @override
  String get vehiclesNoCarsTitle => 'Пока нет автомобилей';

  @override
  String get vehiclesRemoveCar => 'Удалить автомобиль';

  @override
  String vehiclesRemoveCarMessage(Object name) {
    return 'Удалить «$name»? Все записи о заправках, расходах и сервисе будут удалены.';
  }

  @override
  String vehiclesServiceDue(Object vehicle, Object date) {
    return 'Техобслуживание $vehicle — $date';
  }

  @override
  String get vehiclesStatusActive => 'Активен';

  @override
  String get vehiclesStatusInactive => 'Неактивен';

  @override
  String get vehiclesStatusMaintenance => 'На обслуживании';

  @override
  String get vehiclesTypeAirplane => 'Самолёт';

  @override
  String get vehiclesTypeBoat => 'Лодка';

  @override
  String get vehiclesTypeBus => 'Автобус';

  @override
  String get vehiclesTypeCar => 'Легковой';

  @override
  String get vehiclesTypeGenerator => 'Генератор';

  @override
  String get vehiclesTypeMotorcycle => 'Мотоцикл';

  @override
  String get vehiclesTypeOther => 'Другое';

  @override
  String get vehiclesTypeTractor => 'Трактор';

  @override
  String get vehiclesTypeTruck => 'Грузовик';

  @override
  String get vehiclesVehicleFallback => 'Автомобиль';

  @override
  String get vehiclesWidgetUnavailable =>
      'Этот автомобиль больше недоступен. Выберите другой в настройках виджета.';

  @override
  String get commonError => 'Ошибка';

  @override
  String get settingsColorThemeTitle => 'Цветовая тема';

  @override
  String get settingsColorThemeClassic => 'Классическая';

  @override
  String get settingsColorThemeHint =>
      'Выберите цвета приложения. Светлый и тёмный режимы следуют настройке темы.';

  @override
  String get settingsColorThemeLocked => 'Цветовые темы доступны в Pro.';

  @override
  String get settingsColorThemeTeal => 'Бирюзовая';

  @override
  String get settingsColorThemeRoadBlue => 'Дорожный синий';

  @override
  String get settingsColorThemeAsphalt => 'Асфальт';

  @override
  String get settingsColorThemeRacing => 'Гоночный зелёный';

  @override
  String get settingsColorThemePlum => 'Сливовая';

  @override
  String get statusNothingDue => 'Ничего не к сроку';

  @override
  String statusOverdueCount(int count) {
    return '$count просрочено';
  }

  @override
  String statusDueSoonCount(int count) {
    return '$count скоро';
  }

  @override
  String statusOnTrackCount(int count) {
    return '$count в срок';
  }

  @override
  String get settingsRowsFormats => 'Форматы и единицы';

  @override
  String reportsAnswerLoss(String amount) {
    return 'Вы потратили на $amount больше, чем заработали.';
  }

  @override
  String reportsAnswerProfit(String amount) {
    return 'Вы заработали на $amount больше, чем потратили.';
  }

  @override
  String get reportsAnswerEven => 'Доходы и расходы равны.';

  @override
  String odometerPadSince(String distance) {
    return '$distance с последнего показания';
  }

  @override
  String get odometerPadDeleteDigit => 'Удалить цифру';

  @override
  String maintenanceTotalYear(String amount) {
    return '$amount за 12 месяцев';
  }

  @override
  String garageDistanceThisMonth(String distance) {
    return '$distance в этом месяце';
  }

  @override
  String garageSpentIn(String month) {
    return 'Расходы за $month';
  }

  @override
  String garageRecordCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count записи',
      many: '$count записей',
      few: '$count записи',
      one: '$count запись',
    );
    return '$_temp0';
  }

  @override
  String get garageFuelUse => 'Расход топлива';

  @override
  String get expenseFormWhatFor => 'На что потрачено?';

  @override
  String get expenseFormNewType => '+ Новый тип';

  @override
  String get serviceFormWorkDone => 'Выполненные работы';

  @override
  String get readingFormQuestion => 'Что показывает одометр?';

  @override
  String get readingFormQuestionHours => 'Что показывает счётчик моточасов?';

  @override
  String readingFormMoreThanLast(String distance) {
    return 'На $distance больше, чем в прошлый раз';
  }

  @override
  String get vehiclesDetailAddReading => 'Добавить показание';

  @override
  String get vehiclesDetailActiveHint =>
      'Неактивные машины сохраняют записи, но новые добавить нельзя.';

  @override
  String get vehiclesCarsTapToEdit => 'Нажмите на машину, чтобы изменить её.';

  @override
  String get vehiclesCarsDeleteNote =>
      'При удалении машины удаляются и её записи, напоминания и другие данные.';

  @override
  String get maintenanceFleetWhoEarned => 'Кто заработал, кто потратил';

  @override
  String get schedulesFormWhicheverFirst => 'Что наступит раньше';

  @override
  String maintenanceChecklistsToGo(int count) {
    return 'Осталось: $count';
  }

  @override
  String get maintenanceChecklistsSavedAsYouTick => 'Сохраняется при отметке.';

  @override
  String get logsSwipeToDelete => 'Смахните строку, чтобы удалить её.';

  @override
  String get insuranceListPastPolicies => 'Прошлые полисы';

  @override
  String get insuranceListPerYear => 'в год';

  @override
  String get maintenanceUsersWhatRolesCan => 'Что может каждая роль';

  @override
  String backupLastBackup(String when) {
    return 'Последняя копия $when';
  }

  @override
  String get backupNoneYet => 'На этом телефоне ещё нет копий';

  @override
  String reportsBiggestShare(String name) {
    return '$name — самая большая доля.';
  }

  @override
  String get settingsProHeadline => 'Pro — для каждой вашей машины.';

  @override
  String get settingsProBilledYearly => 'Оплата раз в год';

  @override
  String get settingsProBilledMonthly => 'Оплата каждый месяц';

  @override
  String get settingsProBilledWeekly => 'Оплата каждую неделю';

  @override
  String get reportsBudgetTitle => 'Бюджет';

  @override
  String reportsBudgetLeft(String left, String budget) {
    return 'Осталось $left из бюджета $budget.';
  }

  @override
  String reportsBudgetOver(String over, String budget) {
    return 'На $over больше бюджета $budget.';
  }

  @override
  String reportsBudgetSpent(String amount) {
    return 'Потрачено $amount';
  }

  @override
  String reportsBudgetPerMonth(String amount, int months) {
    return '$amount в месяц × $months мес.';
  }

  @override
  String get reportsBudgetEmpty =>
      'Задайте месячный бюджет, чтобы сравнивать с ним расходы.';

  @override
  String get reportsBudgetSet => 'Задать бюджет';

  @override
  String get reportsBudgetMonthly => 'Месячный бюджет';

  @override
  String get reportsBudgetHint =>
      'Расходы (топливо, траты и обслуживание) машин в отчёте сравниваются с этой суммой за каждый месяц.';

  @override
  String get reportsBudgetNotSet => 'Не задан';

  @override
  String get logViewShareExpense => 'Поделиться расходом';

  @override
  String get logViewShareFailed =>
      'Не удалось открыть меню «Поделиться». Попробуйте ещё раз.';

  @override
  String shareExpensePaidAt(
    String amount,
    String place,
    String date,
    String category,
  ) {
    return 'Оплачено $amount в $place $date, категория: $category';
  }

  @override
  String shareExpensePaid(String amount, String date, String category) {
    return 'Оплачено $amount $date, категория: $category';
  }

  @override
  String shareIncomeReceived(String amount, String date, String category) {
    return 'Получено $amount $date, категория: $category';
  }

  @override
  String get logViewShareIncome => 'Поделиться доходом';

  @override
  String get logViewShareFuel => 'Поделиться заправкой';

  @override
  String get logViewShareService => 'Поделиться обслуживанием';
}
