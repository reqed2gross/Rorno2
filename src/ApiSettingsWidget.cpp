#include "ApiSettingsWidget.h"
#include "PlatformHelper.h"

#include <QDir>
#include <QHBoxLayout>
#include <QSettings>
#include <QVBoxLayout>
#include <QtGlobal>

namespace {
constexpr const char* kSettingsGroup = "Rule34Api";
constexpr const char* kKeyApiKey = "api_key";
constexpr const char* kKeyUserId = "user_id";

QString iniFilePath()
{
    return QDir(PlatformHelper::appDataDir()).filePath(QStringLiteral("rorno_settings.ini"));
}
} // namespace

ApiSettingsWidget::ApiSettingsWidget(QWidget* parent)
    : QWidget(parent)
{
    m_flashTimer = new QTimer(this);
    m_flashTimer->setInterval(24);

    setupUi();
    loadFromStorage();
    applyTheme();

    connect(m_toggleEyeBtn, &QPushButton::clicked, this, &ApiSettingsWidget::togglePasswordVisibility);
    connect(m_saveBtn, &QPushButton::clicked, this, &ApiSettingsWidget::onSaveClicked);
    connect(m_apiKeyEdit, &QLineEdit::returnPressed, this, &ApiSettingsWidget::onSaveClicked);
    connect(m_userIdEdit, &QLineEdit::returnPressed, this, &ApiSettingsWidget::onSaveClicked);

    connect(m_flashTimer, &QTimer::timeout, this, [this]() {
        ++m_flashStep;
        const qreal t = qBound<qreal>(0.0, static_cast<qreal>(m_flashStep) / 14.0, 1.0);
        const int alpha = qRound(255.0 * (1.0 - t * 0.25));
        m_statusLabel->setStyleSheet(QStringLiteral(
                                         "font-family: \"Segoe UI\"; font-size: 14px; font-weight: 600; "
                                         "color: rgba(%1, %2, %3, %4); background: transparent;")
                                         .arg(m_activeStatusColor.red())
                                         .arg(m_activeStatusColor.green())
                                         .arg(m_activeStatusColor.blue())
                                         .arg(alpha));

        if (t >= 1.0) {
            m_flashTimer->stop();
        }
    });
}

void ApiSettingsWidget::setupUi()
{
    setObjectName(QStringLiteral("ApiSettingsPanel"));
    setAttribute(Qt::WA_StyledBackground, true);

    auto* mainLayout = new QVBoxLayout(this);
    mainLayout->setContentsMargins(14, 14, 14, 14);
    mainLayout->setSpacing(10);

    auto* topRow = new QHBoxLayout();
    topRow->setSpacing(10);

    m_apiKeyEdit = new QLineEdit(this);
    m_apiKeyEdit->setObjectName(QStringLiteral("ApiKeyInput"));
    m_apiKeyEdit->setPlaceholderText(QStringLiteral("API Key (сохраняется навсегда)"));
    m_apiKeyEdit->setEchoMode(QLineEdit::Password);
    m_apiKeyEdit->setMinimumHeight(46);
    m_apiKeyEdit->setClearButtonEnabled(false);

    m_toggleEyeBtn = new QPushButton(QStringLiteral("Показать"), this);
    m_toggleEyeBtn->setObjectName(QStringLiteral("ToggleApiKeyBtn"));
    m_toggleEyeBtn->setMinimumHeight(46);
    m_toggleEyeBtn->setMinimumWidth(104);

    topRow->addWidget(m_apiKeyEdit, 1);
    topRow->addWidget(m_toggleEyeBtn);

    auto* bottomRow = new QHBoxLayout();
    bottomRow->setSpacing(10);

    m_userIdEdit = new QLineEdit(this);
    m_userIdEdit->setObjectName(QStringLiteral("UserIdInput"));
    m_userIdEdit->setPlaceholderText(QStringLiteral("User ID"));
    m_userIdEdit->setMinimumHeight(46);

    m_saveBtn = new QPushButton(QStringLiteral("Сохранить / Привязать"), this);
    m_saveBtn->setObjectName(QStringLiteral("SaveApiBtn"));
    m_saveBtn->setMinimumHeight(46);

    bottomRow->addWidget(m_userIdEdit, 1);
    bottomRow->addWidget(m_saveBtn);

    m_statusLabel = new QLabel(this);
    m_statusLabel->setObjectName(QStringLiteral("ApiStatusLabel"));
    m_statusLabel->setWordWrap(true);

    mainLayout->addLayout(topRow);
    mainLayout->addLayout(bottomRow);
    mainLayout->addWidget(m_statusLabel);
}

void ApiSettingsWidget::togglePasswordVisibility()
{
    m_passwordVisible = !m_passwordVisible;
    m_apiKeyEdit->setEchoMode(m_passwordVisible ? QLineEdit::Normal : QLineEdit::Password);
    m_toggleEyeBtn->setText(m_passwordVisible ? QStringLiteral("Скрыть") : QStringLiteral("Показать"));
    m_apiKeyEdit->setFocus();
}

ApiCredentials ApiSettingsWidget::credentials() const
{
    return ApiCredentials{
        m_apiKeyEdit->text().trimmed(),
        m_userIdEdit->text().trimmed()
    };
}

void ApiSettingsWidget::loadFromStorage()
{
    QSettings settings(iniFilePath(), QSettings::IniFormat);
    settings.beginGroup(QLatin1String(kSettingsGroup));
    const QString savedKey = settings.value(QLatin1String(kKeyApiKey)).toString().trimmed();
    const QString savedUserId = settings.value(QLatin1String(kKeyUserId)).toString().trimmed();
    settings.endGroup();

    m_apiKeyEdit->setText(savedKey);
    m_userIdEdit->setText(savedUserId);

    if (!savedKey.isEmpty() || !savedUserId.isEmpty()) {
        m_activeStatusColor = QColor(0xE0, 0x91, 0x45);
        m_statusLabel->setText(QStringLiteral("Данные загружены из локального хранилища настроек."));
    } else {
        m_activeStatusColor = QColor(0x9E, 0x9E, 0xA8);
        m_statusLabel->setText(QStringLiteral("Введите API Key и User ID и нажмите «Сохранить / Привязать»."));
    }
}

void ApiSettingsWidget::saveToStorage(const QString& apiKey, const QString& userId)
{
    const QString cleanKey = apiKey.trimmed();
    const QString cleanUserId = userId.trimmed();

    QSettings settings(iniFilePath(), QSettings::IniFormat);
    settings.beginGroup(QLatin1String(kSettingsGroup));
    settings.setValue(QLatin1String(kKeyApiKey), cleanKey);
    settings.setValue(QLatin1String(kKeyUserId), cleanUserId);
    settings.endGroup();
    settings.sync();
}

void ApiSettingsWidget::onSaveClicked()
{
    const ApiCredentials creds = credentials();
    saveToStorage(creds.apiKey, creds.userId);

    if (creds.apiKey.isEmpty() && creds.userId.isEmpty()) {
        startStatusFlash(
            QStringLiteral("Очищено и сохранено (пустые значения)."),
            QColor(0xC8, 0x75, 0x00));
    } else if (creds.apiKey.isEmpty() || creds.userId.isEmpty()) {
        startStatusFlash(
            QStringLiteral("Сохранено частично (указан только один параметр)."),
            QColor(0xE0, 0x91, 0x45));
    } else {
        startStatusFlash(
            QStringLiteral("API Key и User ID сохранены и привязаны."),
            QColor(0x4C, 0xAF, 0x50));
    }

    emit credentialsSaved(creds.apiKey, creds.userId);
}

void ApiSettingsWidget::startStatusFlash(const QString& message, const QColor& accentColor)
{
    m_statusLabel->setText(message);
    m_activeStatusColor = accentColor;
    m_flashStep = 0;
    m_flashTimer->start();
}

void ApiSettingsWidget::setDarkTheme(bool dark)
{
    m_darkTheme = dark;
    applyTheme();
}

void ApiSettingsWidget::applyTheme()
{
    if (m_darkTheme) {
        setStyleSheet(QStringLiteral(
            "QWidget#ApiSettingsPanel { background-color: rgba(24, 24, 27, 235); "
            "border: 1px solid rgba(224, 145, 69, 75); border-radius: 12px; font-family: \"Segoe UI\"; }"
            "QLineEdit { background-color: #141417; color: #F4F4F6; "
            "border: 1px solid #2E2E36; border-radius: 10px; padding: 8px 12px; font-size: 15px; }"
            "QLineEdit:focus { border: 1px solid #E09145; }"
            "QPushButton { background-color: #232329; color: #F4F4F6; "
            "border: 1px solid #383842; border-radius: 10px; padding: 8px 14px; font-size: 14px; font-weight: 600; }"
            "QPushButton:pressed { border-color: #E09145; color: #E09145; }"
            "QPushButton#SaveApiBtn { background-color: #C87500; color: #FFFFFF; border: none; padding: 8px 16px; }"
            "QPushButton#SaveApiBtn:pressed { background-color: #9A5800; }"));
    } else {
        setStyleSheet(QStringLiteral(
            "QWidget#ApiSettingsPanel { background-color: rgba(255, 255, 255, 240); "
            "border: 1px solid rgba(200, 117, 0, 85); border-radius: 12px; font-family: \"Segoe UI\"; }"
            "QLineEdit { background-color: #F7F5F2; color: #18181B; "
            "border: 1px solid #D4D4D8; border-radius: 10px; padding: 8px 12px; font-size: 15px; }"
            "QLineEdit:focus { border: 1px solid #C87500; }"
            "QPushButton { background-color: #EFECE6; color: #18181B; "
            "border: 1px solid #D4D4D8; border-radius: 10px; padding: 8px 14px; font-size: 14px; font-weight: 600; }"
            "QPushButton:pressed { border-color: #C87500; color: #9E5800; }"
            "QPushButton#SaveApiBtn { background-color: #C87500; color: #FFFFFF; border: none; padding: 8px 16px; }"
            "QPushButton#SaveApiBtn:pressed { background-color: #9A5800; }"));
    }

    m_statusLabel->setStyleSheet(QStringLiteral(
                                     "font-family: \"Segoe UI\"; font-size: 14px; font-weight: 600; "
                                     "color: rgb(%1, %2, %3); background: transparent;")
                                     .arg(m_activeStatusColor.red())
                                     .arg(m_activeStatusColor.green())
                                     .arg(m_activeStatusColor.blue()));
}