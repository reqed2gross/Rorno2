#pragma once

#include "AnimationController.h"
#include "ApiSettingsWidget.h"
#include "appcontroller.h"
#include "FavoritesManager.h"
#include "HotkeysManager.h"
#include "MainFeedWidget.h"
#include "MediaCache.h"
#include "MediaViewerDialog.h"
#include "Rule34Client.h"
#include "SearchController.h"
#include "SettingsManager.h"
#include "TextWindow.h"
#include "ThemeManager.h"
#include "WelcomeOverlay.h"

#include <QList>
#include <QMainWindow>
#include <QPushButton>
#include <QStackedWidget>

class QEvent;
class QKeyEvent;
class QResizeEvent;

class MainWindow : public QMainWindow
{
    Q_OBJECT

public:
    explicit MainWindow(QWidget* parent = nullptr);

protected:
    void resizeEvent(QResizeEvent* event) override;
    void keyPressEvent(QKeyEvent* event) override;
    void changeEvent(QEvent* event) override;

private:
    QWidget* buildSettingsPage();
    void applySettingsToUi();
    void triggerSearch(const QString& tags);
    void renderPosts(const QList<PostItem>& posts);
    void openPostAt(int index);
    void updateOverlayGeometry();

    AppController* m_appController = nullptr;
    SettingsManager* m_settingsManager = nullptr;
    TextWindow* m_textWindow = nullptr;
    ThemeManager* m_themeManager = nullptr;
    AnimationController* m_animationController = nullptr;
    HotkeysManager* m_hotkeysManager = nullptr;
    Rule34Client* m_client = nullptr;
    SearchController* m_searchController = nullptr;
    FavoritesManager* m_favorites = nullptr;
    MediaCache* m_cache = nullptr;

    QStackedWidget* m_pages = nullptr;
    MainFeedWidget* m_feedPage = nullptr;
    QWidget* m_settingsPage = nullptr;
    ApiSettingsWidget* m_apiSettingsWidget = nullptr;
    QPushButton* m_themeQuickButton = nullptr;
    WelcomeOverlay* m_welcomeOverlay = nullptr;

    QList<PostItem> m_allPosts;
    QList<PostItem> m_currentPosts;
    int m_selectedIndex = -1;
    bool m_onlyFavoritesMode = false;
    bool m_hudHidden = false;
};