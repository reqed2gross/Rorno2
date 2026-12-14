#include "WelcomeOverlay.h"

#include <QFont>
#include <QGraphicsOpacityEffect>
#include <QPainter>
#include <QPropertyAnimation>
#include <QVBoxLayout>

WelcomeOverlay::WelcomeOverlay(QWidget* parent)
    : QWidget(parent)
{
    setAttribute(Qt::WA_StyledBackground, true);

    m_greetings = {
        QStringLiteral("Welcome to Rorno"),
        QStringLiteral("Лента готова к запуску на Moto G60s"),
        QStringLiteral("Ключи API и избранное сохраняются автоматически"),
        QStringLiteral("Кэш медиа настроен для мобильного режима"),
        QStringLiteral("Нажмите «Открыть ленту» для перехода")
    };

    m_opacityEffect = new QGraphicsOpacityEffect(this);
    m_opacityEffect->setOpacity(0.0);
    setGraphicsEffect(m_opacityEffect);

    m_fadeAnim = new QPropertyAnimation(m_opacityEffect, QByteArrayLiteral("opacity"), this);
    m_fadeAnim->setDuration(320);
    m_fadeAnim->setEasingCurve(QEasingCurve::OutCubic);

    auto* rootLayout = new QVBoxLayout(this);
    rootLayout->setContentsMargins(20, 36, 20, 36);
    rootLayout->setAlignment(Qt::AlignCenter);

    m_card = new QWidget(this);
    m_card->setObjectName(QStringLiteral("WelcomeCard"));
    m_card->setStyleSheet(QStringLiteral(
        "QWidget#WelcomeCard {"
        "  background-color: rgba(18, 22, 31, 232);"
        "  border: 1px solid rgba(148, 163, 184, 55);"
        "  border-radius: 22px;"
        "}"
        "QLabel#OverlayTitle {"
        "  color: #FFFFFF;"
        "  font-size: 30px;"
        "  font-weight: 700;"
        "  background: transparent;"
        "}"
        "QLabel#OverlayGreeting {"
        "  color: #CBD5E1;"
        "  font-size: 16px;"
        "  background: transparent;"
        "}"
        "QPushButton#OpenFeedButton {"
        "  background-color: #B56E18;"
        "  color: #FFFFFF;"
        "  border: none;"
        "  border-radius: 14px;"
        "  padding: 16px 24px;"
        "  font-size: 17px;"
        "  font-weight: 600;"
        "  min-height: 54px;"
        "}"
        "QPushButton#OpenFeedButton:pressed {"
        "  background-color: #CC7E1E;"
        "}"
        ));

    auto* cardLayout = new QVBoxLayout(m_card);
    cardLayout->setContentsMargins(24, 32, 24, 28);
    cardLayout->setSpacing(16);

    QFont titleFont(QStringLiteral("Segoe UI"));
    titleFont.setPointSize(24);
    titleFont.setBold(true);
    titleFont.setStyleStrategy(QFont::PreferAntialias);

    m_titleLabel = new QLabel(QStringLiteral("Rorno"), m_card);
    m_titleLabel->setObjectName(QStringLiteral("OverlayTitle"));
    m_titleLabel->setFont(titleFont);
    m_titleLabel->setAlignment(Qt::AlignCenter);

    QFont greetingFont(QStringLiteral("Segoe UI"));
    greetingFont.setPointSize(13);
    greetingFont.setStyleStrategy(QFont::PreferAntialias);

    m_greetingLabel = new QLabel(m_greetings.first(), m_card);
    m_greetingLabel->setObjectName(QStringLiteral("OverlayGreeting"));
    m_greetingLabel->setFont(greetingFont);
    m_greetingLabel->setAlignment(Qt::AlignCenter);
    m_greetingLabel->setWordWrap(true);

    m_openButton = new QPushButton(QStringLiteral("Открыть ленту"), m_card);
    m_openButton->setObjectName(QStringLiteral("OpenFeedButton"));
    m_openButton->setFont(greetingFont);

    cardLayout->addWidget(m_titleLabel);
    cardLayout->addWidget(m_greetingLabel);
    cardLayout->addSpacing(8);
    cardLayout->addWidget(m_openButton);

    rootLayout->addWidget(m_card);

    connect(m_openButton, &QPushButton::clicked, this, [this]() {
        emit openFeedRequested();
        dismissOverlay();
    });

    m_greetingTimer.setInterval(2300);
    connect(&m_greetingTimer, &QTimer::timeout, this, &WelcomeOverlay::rotateGreeting);
}

void WelcomeOverlay::startIntro()
{
    m_greetingIndex = 0;
    if (!m_greetings.isEmpty()) {
        m_greetingLabel->setText(m_greetings.first());
    }

    if (parentWidget()) {
        resize(parentWidget()->size());
    }

    show();
    raise();

    m_fadeAnim->stop();
    disconnect(m_fadeAnim, &QPropertyAnimation::finished, this, nullptr);
    m_opacityEffect->setOpacity(0.0);
    m_fadeAnim->setStartValue(0.0);
    m_fadeAnim->setEndValue(1.0);
    m_fadeAnim->start();

    m_greetingTimer.start();
}

void WelcomeOverlay::dismissOverlay()
{
    m_greetingTimer.stop();

    m_fadeAnim->stop();
    disconnect(m_fadeAnim, &QPropertyAnimation::finished, this, nullptr);
    m_fadeAnim->setStartValue(m_opacityEffect->opacity());
    m_fadeAnim->setEndValue(0.0);

    connect(m_fadeAnim, &QPropertyAnimation::finished, this, [this]() {
        hide();
        emit overlayDismissed();
    });

    m_fadeAnim->start();
}

void WelcomeOverlay::paintEvent(QPaintEvent* event)
{
    Q_UNUSED(event);
    QPainter painter(this);
    painter.fillRect(rect(), QColor(9, 11, 16, 190));
}

void WelcomeOverlay::resizeEvent(QResizeEvent* event)
{
    QWidget::resizeEvent(event);
    if (m_card) {
        const int maxWidth = qMax(260, qMin(width() - 36, 460));
        m_card->setMaximumWidth(maxWidth);
        m_card->setMinimumWidth(qMin(width() - 36, maxWidth));
    }
}

void WelcomeOverlay::rotateGreeting()
{
    if (m_greetings.isEmpty()) {
        return;
    }
    m_greetingIndex = (m_greetingIndex + 1) % m_greetings.size();
    m_greetingLabel->setText(m_greetings.at(m_greetingIndex));
}