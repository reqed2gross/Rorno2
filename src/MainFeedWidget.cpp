#include "MainFeedWidget.h"

#include <QHBoxLayout>
#include <QSizePolicy>
#include <QVBoxLayout>

MainFeedWidget::MainFeedWidget(QWidget* parent)
    : QWidget(parent)
{
    setupUi();
}

void MainFeedWidget::setupUi()
{
    setAttribute(Qt::WA_StyledBackground, true);
    setStyleSheet(QStringLiteral(
        "MainFeedWidget {"
        "    background-color: #121212;"
        "    font-family: \"Segoe UI\";"
        "}"
        "QWidget#TopNavBar {"
        "    background-color: #181818;"
        "    border-bottom: 1px solid #262626;"
        "}"
        "QLabel#FeedHeaderTitle {"
        "    color: #FFFFFF;"
        "    font-size: 18px;"
        "    font-weight: 700;"
        "}"
        "QLabel#FeedCounterLabel {"
        "    color: #E09145;"
        "    font-size: 14px;"
        "    font-weight: 600;"
        "}"
        "QLineEdit, QComboBox {"
        "    background-color: #1B1B1F;"
        "    color: #F4F4F6;"
        "    border: 1px solid #32323A;"
        "    border-radius: 10px;"
        "    padding: 8px 12px;"
        "    font-size: 15px;"
        "    min-height: 44px;"
        "}"
        "QLineEdit:focus, QComboBox:focus {"
        "    border-color: #C87500;"
        "}"
        "QPushButton {"
        "    background-color: #242424;"
        "    color: #F0F0F0;"
        "    font-size: 14px;"
        "    font-weight: 600;"
        "    border: 1px solid #343434;"
        "    border-radius: 10px;"
        "    padding: 8px 12px;"
        "    min-height: 46px;"
        "}"
        "QPushButton:pressed {"
        "    background-color: #2F2F2F;"
        "}"
        "QPushButton#SearchFeedButton {"
        "    background-color: #B56E18;"
        "    color: #FFFFFF;"
        "    border: none;"
        "}"
        "QPushButton#SearchFeedButton:pressed {"
        "    background-color: #CC7E1E;"
        "}"
        "QPushButton#ExitAppButton {"
        "    background-color: #8B261D;"
        "    color: #FFFFFF;"
        "    border: none;"
        "}"
        "QLabel#FeedStatusLabel {"
        "    color: #B8C0D4;"
        "    font-size: 14px;"
        "}"
        "QListWidget#FeedPostsList {"
        "    background-color: #171B24;"
        "    color: #F3F4F6;"
        "    border: 1px solid #262E3D;"
        "    border-radius: 12px;"
        "    padding: 6px;"
        "    font-size: 15px;"
        "}"
        "QListWidget#FeedPostsList::item {"
        "    padding: 14px;"
        "    border-bottom: 1px solid #232A38;"
        "}"
        ));

    auto* mainLayout = new QVBoxLayout(this);
    mainLayout->setContentsMargins(0, 0, 0, 0);
    mainLayout->setSpacing(0);

    m_topBar = new QWidget(this);
    m_topBar->setObjectName(QStringLiteral("TopNavBar"));
    m_topBar->setMinimumHeight(58);

    auto* topLayout = new QHBoxLayout(m_topBar);
    topLayout->setContentsMargins(12, 8, 12, 8);
    topLayout->setSpacing(6);

    m_headerTitle = new QLabel(QStringLiteral("Rorno"), m_topBar);
    m_headerTitle->setObjectName(QStringLiteral("FeedHeaderTitle"));

    m_counterLabel = new QLabel(QStringLiteral("0"), m_topBar);
    m_counterLabel->setObjectName(QStringLiteral("FeedCounterLabel"));

    m_favoritesToggleBtn = new QPushButton(QStringLiteral("★ Все"), m_topBar);
    m_detailsButton = new QPushButton(QStringLiteral("Инфо"), m_topBar);
    m_settingsButton = new QPushButton(QStringLiteral("Настройки"), m_topBar);
    m_backButton = new QPushButton(QStringLiteral("Старт"), m_topBar);
    m_exitButton = new QPushButton(QStringLiteral("Выход"), m_topBar);
    m_exitButton->setObjectName(QStringLiteral("ExitAppButton"));

    topLayout->addWidget(m_headerTitle);
    topLayout->addWidget(m_counterLabel);
    topLayout->addStretch(1);
    topLayout->addWidget(m_favoritesToggleBtn);
    topLayout->addWidget(m_detailsButton);
    topLayout->addWidget(m_settingsButton);
    topLayout->addWidget(m_backButton);
    topLayout->addWidget(m_exitButton);

    m_mediaContainer = new QWidget(this);
    auto* bodyLayout = new QVBoxLayout(m_mediaContainer);
    bodyLayout->setContentsMargins(12, 12, 12, 12);
    bodyLayout->setSpacing(10);

    m_historyCombo = new QComboBox(m_mediaContainer);
    m_historyCombo->setPlaceholderText(QStringLiteral("История запросов..."));

    auto* searchRow = new QHBoxLayout();
    searchRow->setSpacing(8);
    m_tagsEdit = new QLineEdit(m_mediaContainer);
    m_tagsEdit->setPlaceholderText(QStringLiteral("Введите теги для поиска..."));
    m_searchButton = new QPushButton(QStringLiteral("Найти"), m_mediaContainer);
    m_searchButton->setObjectName(QStringLiteral("SearchFeedButton"));
    searchRow->addWidget(m_tagsEdit, 1);
    searchRow->addWidget(m_searchButton);

    auto* blacklistRow = new QHBoxLayout();
    blacklistRow->setSpacing(8);
    m_blacklistEdit = new QLineEdit(m_mediaContainer);
    m_blacklistEdit->setPlaceholderText(QStringLiteral("Чёрный список тегов (через пробел или запятую)..."));
    m_applyBlacklistBtn = new QPushButton(QStringLiteral("Фильтр"), m_mediaContainer);
    blacklistRow->addWidget(m_blacklistEdit, 1);
    blacklistRow->addWidget(m_applyBlacklistBtn);

    m_statusLabel = new QLabel(QStringLiteral("Лента готова к работе."), m_mediaContainer);
    m_statusLabel->setObjectName(QStringLiteral("FeedStatusLabel"));
    m_statusLabel->setWordWrap(true);

    m_postsList = new QListWidget(m_mediaContainer);
    m_postsList->setObjectName(QStringLiteral("FeedPostsList"));
    m_postsList->setSizePolicy(QSizePolicy::Expanding, QSizePolicy::Expanding);

    bodyLayout->addWidget(m_historyCombo);
    bodyLayout->addLayout(searchRow);
    bodyLayout->addLayout(blacklistRow);
    bodyLayout->addWidget(m_statusLabel);
    bodyLayout->addWidget(m_postsList, 1);

    mainLayout->addWidget(m_topBar);
    mainLayout->addWidget(m_mediaContainer, 1);

    auto emitSearch = [this]() {
        emit searchRequested(m_tagsEdit->text().trimmed());
    };

    connect(m_searchButton, &QPushButton::clicked, this, emitSearch);
    connect(m_tagsEdit, &QLineEdit::returnPressed, this, emitSearch);
    connect(m_historyCombo, &QComboBox::textActivated, this, [this](const QString& text) {
        const QString clean = text.trimmed();
        if (!clean.isEmpty()) {
            m_tagsEdit->setText(clean);
            emit searchRequested(clean);
        }
    });
    connect(m_applyBlacklistBtn, &QPushButton::clicked, this, [this]() {
        emit blacklistChanged(m_blacklistEdit->text());
    });
    connect(m_blacklistEdit, &QLineEdit::returnPressed, this, [this]() {
        emit blacklistChanged(m_blacklistEdit->text());
    });
    connect(m_favoritesToggleBtn, &QPushButton::clicked, this, [this]() {
        m_onlyFavoritesMode = !m_onlyFavoritesMode;
        m_favoritesToggleBtn->setText(m_onlyFavoritesMode ? QStringLiteral("★ Избр.") : QStringLiteral("★ Все"));
        emit favoritesFilterRequested(m_onlyFavoritesMode);
    });
    connect(m_detailsButton, &QPushButton::clicked, this, &MainFeedWidget::detailsRequested);
    connect(m_settingsButton, &QPushButton::clicked, this, &MainFeedWidget::settingsRequested);
    connect(m_backButton, &QPushButton::clicked, this, &MainFeedWidget::backToWelcomeClicked);
    connect(m_exitButton, &QPushButton::clicked, this, &MainFeedWidget::exitRequested);

    connect(m_postsList, &QListWidget::itemClicked, this, [this](QListWidgetItem* item) {
        if (!item) {
            return;
        }
        emit postSelected(item->data(Qt::UserRole).toInt());
    });
}

void MainFeedWidget::setStatusText(const QString& text)
{
    if (m_statusLabel) {
        m_statusLabel->setText(text);
    }
}

void MainFeedWidget::setCounterText(const QString& text)
{
    if (m_counterLabel) {
        m_counterLabel->setText(text);
    }
}

void MainFeedWidget::clearPosts()
{
    if (m_postsList) {
        m_postsList->clear();
    }
}

void MainFeedWidget::addPostRow(const QString& title, int postIndex, bool isFavorite)
{
    if (!m_postsList) {
        return;
    }
    const QString prefix = isFavorite ? QStringLiteral("★ ") : QString();
    const QString shownTitle = m_hideTags ? title.section(QStringLiteral(" — "), 0, 0) : title;
    auto* item = new QListWidgetItem(prefix + shownTitle, m_postsList);
    item->setData(Qt::UserRole, postIndex);
}

QString MainFeedWidget::searchTags() const
{
    return m_tagsEdit ? m_tagsEdit->text().trimmed() : QString();
}

void MainFeedWidget::setSearchTags(const QString& tags)
{
    if (m_tagsEdit) {
        m_tagsEdit->setText(tags);
    }
}

QString MainFeedWidget::blacklistText() const
{
    return m_blacklistEdit ? m_blacklistEdit->text() : QString();
}

void MainFeedWidget::setBlacklistText(const QString& raw)
{
    if (m_blacklistEdit) {
        m_blacklistEdit->setText(raw);
    }
}

void MainFeedWidget::setSearchHistory(const QStringList& history)
{
    if (!m_historyCombo) {
        return;
    }
    const QString current = m_historyCombo->currentText();
    m_historyCombo->clear();
    m_historyCombo->addItems(history);
    if (!current.isEmpty()) {
        m_historyCombo->setEditText(current);
    }
}

void MainFeedWidget::setPanelsVisibility(bool hideCreds, bool hideBlacklist, bool hideStatus, bool hideTags)
{
    Q_UNUSED(hideCreds);
    m_hideTags = hideTags;
    if (m_blacklistEdit) {
        m_blacklistEdit->setVisible(!hideBlacklist);
    }
    if (m_applyBlacklistBtn) {
        m_applyBlacklistBtn->setVisible(!hideBlacklist);
    }
    if (m_statusLabel) {
        m_statusLabel->setVisible(!hideStatus);
    }
}

void MainFeedWidget::focusSearchInput()
{
    if (m_tagsEdit) {
        m_tagsEdit->setFocus();
    }
}

bool MainFeedWidget::isSearchInputFocused() const
{
    return m_tagsEdit && m_tagsEdit->hasFocus();
}

bool MainFeedWidget::isAnyInputFocused() const
{
    return (m_tagsEdit && m_tagsEdit->hasFocus())
    || (m_blacklistEdit && m_blacklistEdit->hasFocus());
}