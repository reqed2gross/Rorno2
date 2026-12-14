#include "MainWindow.h"

#include <QCoreApplication>
#include <QEvent>
#include <QKeyEvent>
#include <QResizeEvent>
#include <QVBoxLayout>

MainWindow::MainWindow(QWidget* parent)
    : QMainWindow(parent)
{
    m_appController = new AppController(this);
    m_settingsManager = new SettingsManager(this, this);
    m_settingsManager->load();

    m_textWindow = new TextWindow(this);
    m_themeManager = new ThemeManager(m_textWindow, this);
    m_animationController = new AnimationController(this);
    m_animationController->setIdleTimeoutMs(m_settingsManager->data().idleHideTimeoutMs);

    m_hotkeysManager = new HotkeysManager(this);
    m_client = new Rule34Client(this);
    m_searchController = new SearchController(this);
    m_searchController->setBlacklistFromRaw(m_settingsManager->data().blacklistRaw);

    m_favorites = new FavoritesManager(this);
    m_cache = new MediaCache(m_appController->cacheRootPath(), this);

    m_client->setCredentials(m_appController->apiKey(), m_appController->userId());

    m_pages = new QStackedWidget(this);
    m_feedPage = new MainFeedWidget(this);
    m_settingsPage = buildSettingsPage();

    m_pages->addWidget(m_feedPage);
    m_pages->addWidget(m_settingsPage);
    m_pages->setCurrentWidget(m_feedPage);
    setCentralWidget(m_pages);

    m_welcomeOverlay = new WelcomeOverlay(this);
    updateOverlayGeometry();

    connect(m_welcomeOverlay, &WelcomeOverlay::openFeedRequested, this, [this]() {
        m_pages->setCurrentWidget(m_feedPage);
        if (m_settingsManager->data().startInSearchMode) {
            m_feedPage->focusSearchInput();
            triggerSearch(m_feedPage->searchTags());
        } else {
            m_onlyFavoritesMode = true;
            emit m_feedPage->favoritesFilterRequested(true);
        }
    });

    connect(m_feedPage, &MainFeedWidget::searchRequested, this, &MainWindow::triggerSearch);
    connect(m_feedPage, &MainFeedWidget::blacklistChanged, this, [this](const QString& raw) {
        m_settingsManager->setBlacklistRaw(raw);
        m_searchController->setBlacklistFromRaw(raw);
        renderPosts(m_allPosts);
    });
    connect(m_feedPage, &MainFeedWidget::favoritesFilterRequested, this, [this](bool onlyFav) {
        m_onlyFavoritesMode = onlyFav;
        renderPosts(m_allPosts);
    });
    connect(m_feedPage, &MainFeedWidget::detailsRequested, this, [this]() {
        const PostItem* current = (m_selectedIndex >= 0 && m_selectedIndex < m_currentPosts.size())
        ? &m_currentPosts.at(m_selectedIndex)
        : nullptr;
        const QString details = m_textWindow->buildPostDetails(current, HotkeysManager::helpSectionText());
        m_textWindow->setTextContent(QStringLiteral("Информация и управление"), details);
        m_textWindow->exec();
    });
    connect(m_feedPage, &MainFeedWidget::settingsRequested, this, [this]() {
        m_settingsManager->syncFormFromData();
        m_apiSettingsWidget->loadFromStorage();
        m_pages->setCurrentWidget(m_settingsPage);
    });
    connect(m_feedPage, &MainFeedWidget::postSelected, this, &MainWindow::openPostAt);
    connect(m_feedPage, &MainFeedWidget::backToWelcomeClicked, this, [this]() {
        if (m_welcomeOverlay) {
            updateOverlayGeometry();
            m_welcomeOverlay->startIntro();
        }
    });
    connect(m_feedPage, &MainFeedWidget::exitRequested, this, &QCoreApplication::quit);

    connect(m_client, &Rule34Client::postsFetched, this, [this](const QList<PostItem>& posts) {
        m_animationController->stopSkeleton();
        const QList<PostItem> filtered = m_searchController->filterPosts(posts);
        m_allPosts = filtered;
        renderPosts(m_allPosts);
        m_feedPage->setStatusText(
            QStringLiteral("Найдено: %1 (после фильтра: %2)")
                .arg(posts.size())
                .arg(filtered.size())
            );
    });

    connect(m_client, &Rule34Client::requestFailed, this, [this](const QString& errorText) {
        m_animationController->stopSkeleton();
        m_feedPage->setStatusText(QStringLiteral("Ошибка загрузки: %1").arg(errorText));
    });

    connect(m_animationController, &AnimationController::skeletonTick, this, [this](const QString& frameText) {
        m_feedPage->setStatusText(frameText);
    });

    connect(m_settingsManager, &SettingsManager::backRequested, this, [this]() {
        m_pages->setCurrentWidget(m_feedPage);
    });
    connect(m_settingsManager, &SettingsManager::previewAppearanceChanged, this,
            [this](const QString& themeName, const QString& fontFamily, int fontSizePt) {
                m_themeManager->applyAppearance(
                    this,
                    m_feedPage->mediaContainerWidget(),
                    m_feedPage->gridContainerWidget(),
                    m_feedPage->tagsLabelWidget(),
                    m_feedPage->statusLabelWidget(),
                    m_feedPage->counterLabelWidget(),
                    m_themeQuickButton,
                    themeName,
                    fontFamily,
                    fontSizePt
                    );
            });
    connect(m_settingsManager, &SettingsManager::settingsSaved, this, [this]() {
        applySettingsToUi();
        m_pages->setCurrentWidget(m_feedPage);
        triggerSearch(m_feedPage->searchTags());
    });

    connect(m_apiSettingsWidget, &ApiSettingsWidget::credentialsSaved, this,
            [this](const QString& apiKey, const QString& userId) {
                m_appController->setCredentials(apiKey, userId);
                m_client->setCredentials(apiKey, userId);
                m_feedPage->setStatusText(QStringLiteral("API Key и User ID обновлены."));
            });

    connect(m_hotkeysManager, &HotkeysManager::enterFeedRequested, this, [this]() {
        if (m_welcomeOverlay && m_welcomeOverlay->isVisible()) {
            m_welcomeOverlay->dismissOverlay();
            m_pages->setCurrentWidget(m_feedPage);
        }
    });
    connect(m_hotkeysManager, &HotkeysManager::exitTagsTypingRequested, this, [this]() {
        m_feedPage->focusSearchInput();
        clearFocus();
    });
    connect(m_hotkeysManager, &HotkeysManager::clearFocusRequested, this, [this]() {
        if (QWidget* fw = focusWidget()) {
            fw->clearFocus();
        }
    });
    connect(m_hotkeysManager, &HotkeysManager::prevPostRequested, this, [this]() {
        if (!m_currentPosts.isEmpty()) {
            const int prevIdx = (m_selectedIndex <= 0) ? (m_currentPosts.size() - 1) : (m_selectedIndex - 1);
            openPostAt(prevIdx);
        }
    });
    connect(m_hotkeysManager, &HotkeysManager::nextPostRequested, this, [this]() {
        if (!m_currentPosts.isEmpty()) {
            const int nextIdx = (m_selectedIndex + 1) % m_currentPosts.size();
            openPostAt(nextIdx);
        }
    });
    connect(m_hotkeysManager, &HotkeysManager::toggleFullscreenRequested, this, [this]() {
        if (isFullScreen()) {
            showNormal();
#if defined(Q_OS_ANDROID)
            showMaximized();
#endif
        } else {
            showFullScreen();
        }
    });
    connect(m_hotkeysManager, &HotkeysManager::toggleFavoriteRequested, this, [this]() {
        if (m_selectedIndex >= 0 && m_selectedIndex < m_currentPosts.size()) {
            m_favorites->toggleFavorite(m_currentPosts.at(m_selectedIndex).id);
            renderPosts(m_allPosts);
        }
    });
    connect(m_hotkeysManager, &HotkeysManager::toggleHudRequested, this, [this]() {
        m_hudHidden = !m_hudHidden;
        m_feedPage->setPanelsVisibility(m_hudHidden, m_hudHidden, m_hudHidden, m_hudHidden);
    });
    connect(m_hotkeysManager, &HotkeysManager::escapePressedRequested, this, [this]() {
        if (m_pages->currentWidget() == m_settingsPage) {
            m_pages->setCurrentWidget(m_feedPage);
        } else if (isFullScreen()) {
            showNormal();
#if defined(Q_OS_ANDROID)
            showMaximized();
#endif
        }
    });

    applySettingsToUi();

    if (!m_settingsManager->data().skipWelcomeScreen) {
        m_welcomeOverlay->startIntro();
    } else {
        m_welcomeOverlay->hide();
        triggerSearch(m_feedPage->searchTags());
    }
}

QWidget* MainWindow::buildSettingsPage()
{
    auto* wrapper = new QWidget(this);
    auto* layout = new QVBoxLayout(wrapper);
    layout->setContentsMargins(0, 0, 0, 0);
    layout->setSpacing(8);

    m_apiSettingsWidget = new ApiSettingsWidget(wrapper);
    m_apiSettingsWidget->setDarkTheme(m_settingsManager->data().darkTheme);
    layout->addWidget(m_apiSettingsWidget);

    m_themeQuickButton = new QPushButton(QStringLiteral("Светлая тема"), wrapper);
    m_themeQuickButton->setMinimumHeight(46);
    connect(m_themeQuickButton, &QPushButton::clicked, this, [this]() {
        const bool nextDark = !m_settingsManager->data().darkTheme;
        const QString nextTheme = nextDark ? QStringLiteral("Тёмная") : QStringLiteral("Светлая");
        m_settingsManager->setThemeAndDark(nextTheme, nextDark);
        m_apiSettingsWidget->setDarkTheme(nextDark);
        applySettingsToUi();
    });
    layout->addWidget(m_themeQuickButton);

    QWidget* settingsForm = m_settingsManager->createSettingsPage(wrapper);
    layout->addWidget(settingsForm, 1);

    return wrapper;
}

void MainWindow::applySettingsToUi()
{
    const AppSettingsData& d = m_settingsManager->data();
    m_animationController->setIdleTimeoutMs(d.idleHideTimeoutMs);
    m_searchController->setBlacklistFromRaw(d.blacklistRaw);
    m_feedPage->setBlacklistText(d.blacklistRaw);
    m_feedPage->setSearchHistory(d.searchHistory);
    m_feedPage->setPanelsVisibility(d.hideCredsPanel, d.hideBlacklistPanel, d.hideStatusLabel, d.hideTagsPanelByDefault);
    if (m_apiSettingsWidget) {
        m_apiSettingsWidget->setDarkTheme(d.darkTheme);
    }
    m_themeManager->applyAppearance(
        this,
        m_feedPage->mediaContainerWidget(),
        m_feedPage->gridContainerWidget(),
        m_feedPage->tagsLabelWidget(),
        m_feedPage->statusLabelWidget(),
        m_feedPage->counterLabelWidget(),
        m_themeQuickButton,
        d.themeName,
        d.fontFamily,
        d.fontSizePt
        );
}

void MainWindow::resizeEvent(QResizeEvent* event)
{
    QMainWindow::resizeEvent(event);
    updateOverlayGeometry();
}

void MainWindow::keyPressEvent(QKeyEvent* event)
{
    const bool welcomeVisible = m_welcomeOverlay && m_welcomeOverlay->isVisible();
    const bool isMainFeed = (m_pages->currentWidget() == m_feedPage) && !welcomeVisible;
    const bool isSettingsPage = (m_pages->currentWidget() == m_settingsPage);

    const bool handled = m_hotkeysManager->handleKeyPress(
        event,
        isActiveWindow(),
        false,
        welcomeVisible,
        m_feedPage->isSearchInputFocused(),
        m_feedPage->isAnyInputFocused(),
        isMainFeed,
        isSettingsPage,
        isFullScreen(),
        false,
        m_settingsManager->data().seekStepSeconds,
        m_settingsManager->data().volumeStepPercent
        );

    if (!handled) {
        QMainWindow::keyPressEvent(event);
    }
}

void MainWindow::changeEvent(QEvent* event)
{
    QMainWindow::changeEvent(event);
    if (event && event->type() == QEvent::WindowStateChange) {
        if (isMinimized() && m_settingsManager && m_settingsManager->data().autoPauseOnMinimize) {
            if (m_animationController) {
                m_animationController->stopSkeleton();
            }
        }
    }
}

void MainWindow::updateOverlayGeometry()
{
    if (m_welcomeOverlay) {
        m_welcomeOverlay->setGeometry(rect());
        if (m_welcomeOverlay->isVisible()) {
            m_welcomeOverlay->raise();
        }
    }
}

void MainWindow::triggerSearch(const QString& tags)
{
    const QString cleanTags = tags.trimmed();
    if (!cleanTags.isEmpty()) {
        m_settingsManager->addSearchHistory(cleanTags);
        m_feedPage->setSearchHistory(m_settingsManager->data().searchHistory);
    }

    m_client->setCredentials(m_appController->apiKey(), m_appController->userId());
    m_animationController->startSkeleton(
        cleanTags.isEmpty() ? QStringLiteral("Загрузка постов")
                            : QStringLiteral("Поиск: %1").arg(cleanTags)
        );
    m_client->fetchPosts(cleanTags, 0, m_settingsManager->data().pageLimit);
}

void MainWindow::renderPosts(const QList<PostItem>& posts)
{
    m_currentPosts.clear();
    m_feedPage->clearPosts();

    for (const PostItem& post : posts) {
        if (m_onlyFavoritesMode && !m_favorites->isFavorite(post.id)) {
            continue;
        }
        m_currentPosts.append(post);
    }

    for (int i = 0; i < m_currentPosts.size(); ++i) {
        const PostItem& post = m_currentPosts.at(i);
        const QString typeMark = post.isVideo ? QStringLiteral("[ВИДЕО] ") : QStringLiteral("[ФОТО] ");
        const QString shortTags = post.tags.simplified().left(85);
        const QString rowText = QStringLiteral("%1#%2 — %3").arg(typeMark, post.id, shortTags);
        m_feedPage->addPostRow(rowText, i, m_favorites->isFavorite(post.id));
    }

    m_feedPage->setCounterText(QString::number(m_currentPosts.size()));
    if (m_selectedIndex >= m_currentPosts.size()) {
        m_selectedIndex = m_currentPosts.isEmpty() ? -1 : 0;
    }
}

void MainWindow::openPostAt(int index)
{
    if (index < 0 || index >= m_currentPosts.size()) {
        return;
    }
    m_selectedIndex = index;

    PostItem post = m_currentPosts.at(index);
    if (m_cache && !post.fileUrl.isEmpty() && m_cache->contains(post.fileUrl)) {
        post.fileUrl = m_cache->pathForUrl(post.fileUrl);
    }

    const AppSettingsData& d = m_settingsManager->data();
    MediaViewerDialog viewer(
        post,
        m_favorites->isFavorite(post.id),
        d.loopVideos,
        d.startMuted,
        d.lastVolumePercent,
        d.seekStepSeconds,
        d.downloadDir,
        this
        );

    connect(&viewer, &MediaViewerDialog::favoriteToggled, this,
            [this](const QString& postId, bool nowFavorite) {
                m_favorites->setFavorite(postId, nowFavorite);
                renderPosts(m_allPosts);
            });
    connect(&viewer, &MediaViewerDialog::volumeChanged, this,
            [this](int vol) {
                m_settingsManager->setLastVolumePercent(vol);
                m_settingsManager->save();
            });
    connect(&viewer, &MediaViewerDialog::mediaSaved, this,
            [this](const QString& savedPath) {
                m_feedPage->setStatusText(QStringLiteral("Файл сохранён: %1").arg(savedPath));
            });

    viewer.exec();
}