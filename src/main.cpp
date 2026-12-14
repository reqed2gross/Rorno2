#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>

#include "AnimationController.h"
#include "FavoritesManager.h"
#include "HotkeysManager.h"
#include "MediaCache.h"
#include "PlatformHelper.h"
#include "Rule34Client.h"
#include "SearchController.h"
#include "SettingsManager.h"
#include "TextWindow.h"
#include "ThemeManager.h"
#include "appcontroller.h"

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("Rorno"));
    app.setOrganizationName(QStringLiteral("Rorno"));

    QQuickStyle::setStyle(QStringLiteral("Basic"));

    PlatformHelper platformHelper;
    SettingsManager settingsManager(platformHelper.appDataDir(),
                                    platformHelper.downloadsDir(),
                                    platformHelper.cacheDir());
    FavoritesManager favoritesManager(platformHelper.appDataDir());
    MediaCache mediaCache(platformHelper.cacheDir());
    Rule34Client rule34Client;
    SearchController searchController;
    ThemeManager themeManager;
    TextWindow textWindow;
    HotkeysManager hotkeysManager;
    AnimationController animationController;
    AppController appController(&settingsManager,
                                &favoritesManager,
                                &mediaCache,
                                &platformHelper);

    themeManager.applyAppearance(settingsManager.themeName(),
                                 settingsManager.fontFamily(),
                                 settingsManager.fontSizePt());
    searchController.setBlacklistFromRaw(settingsManager.blacklistRaw());
    animationController.setIdleTimeoutMs(settingsManager.idleHideTimeoutMs());

    if (appController.hasCredentials()) {
        rule34Client.setCredentials(appController.apiKey(), appController.userId());
    }

    QObject::connect(&appController, &AppController::credentialsChanged,
                     &rule34Client, &Rule34Client::setCredentials);

    QObject::connect(&settingsManager, &SettingsManager::settingsChanged, [&]() {
        themeManager.applyAppearance(settingsManager.themeName(),
                                     settingsManager.fontFamily(),
                                     settingsManager.fontSizePt());
        searchController.setBlacklistFromRaw(settingsManager.blacklistRaw());
        animationController.setIdleTimeoutMs(settingsManager.idleHideTimeoutMs());
    });

    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("platformHelper"), &platformHelper);
    engine.rootContext()->setContextProperty(QStringLiteral("settingsManager"), &settingsManager);
    engine.rootContext()->setContextProperty(QStringLiteral("favoritesManager"), &favoritesManager);
    engine.rootContext()->setContextProperty(QStringLiteral("mediaCache"), &mediaCache);
    engine.rootContext()->setContextProperty(QStringLiteral("rule34Client"), &rule34Client);
    engine.rootContext()->setContextProperty(QStringLiteral("searchController"), &searchController);
    engine.rootContext()->setContextProperty(QStringLiteral("themeManager"), &themeManager);
    engine.rootContext()->setContextProperty(QStringLiteral("textWindow"), &textWindow);
    engine.rootContext()->setContextProperty(QStringLiteral("hotkeysManager"), &hotkeysManager);
    engine.rootContext()->setContextProperty(QStringLiteral("animationController"), &animationController);
    engine.rootContext()->setContextProperty(QStringLiteral("appController"), &appController);

    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     []() { QCoreApplication::exit(-1); }, Qt::QueuedConnection);

    engine.loadFromModule(QStringLiteral("Rule34App"), QStringLiteral("Main"));

    return app.exec();
}