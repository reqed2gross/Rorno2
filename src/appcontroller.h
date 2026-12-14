#pragma once

#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QObject>
#include <QString>
#include <QStringList>

class SettingsManager;
class FavoritesManager;
class MediaCache;
class PlatformHelper;

class AppController : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString apiKey READ apiKey WRITE setApiKey NOTIFY credentialsChanged)
    Q_PROPERTY(QString userId READ userId WRITE setUserId NOTIFY credentialsChanged)
    Q_PROPERTY(bool hasCredentials READ hasCredentials NOTIFY credentialsChanged)
    Q_PROPERTY(QString cacheRootPath READ cacheRootPath CONSTANT)
    Q_PROPERTY(QString downloadsPath READ downloadsPath CONSTANT)
    Q_PROPERTY(bool darkTheme READ darkTheme WRITE setDarkTheme NOTIFY settingsChanged)
    Q_PROPERTY(bool loopVideos READ loopVideos WRITE setLoopVideos NOTIFY settingsChanged)
    Q_PROPERTY(bool startMuted READ startMuted WRITE setStartMuted NOTIFY settingsChanged)
    Q_PROPERTY(int volumePercent READ volumePercent WRITE setVolumePercent NOTIFY settingsChanged)
    Q_PROPERTY(int pageLimit READ pageLimit WRITE setPageLimit NOTIFY settingsChanged)
    Q_PROPERTY(bool skipWelcome READ skipWelcome WRITE setSkipWelcome NOTIFY settingsChanged)
    Q_PROPERTY(QStringList searchHistory READ searchHistory NOTIFY historyChanged)

public:
    explicit AppController(SettingsManager *settings,
                           FavoritesManager *favorites,
                           MediaCache *mediaCache,
                           PlatformHelper *platformHelper,
                           QObject *parent = nullptr);

    QString apiKey() const;
    void setApiKey(const QString &key);

    QString userId() const;
    void setUserId(const QString &id);

    bool hasCredentials() const;

    QString cacheRootPath() const;
    QString downloadsPath() const;

    bool darkTheme() const;
    void setDarkTheme(bool dark);

    bool loopVideos() const;
    void setLoopVideos(bool loop);

    bool startMuted() const;
    void setStartMuted(bool muted);

    int volumePercent() const;
    void setVolumePercent(int vol);

    int pageLimit() const;
    void setPageLimit(int limit);

    bool skipWelcome() const;
    void setSkipWelcome(bool skip);

    QStringList searchHistory() const;

    Q_INVOKABLE void setCredentials(const QString &apiKey, const QString &userId);
    Q_INVOKABLE void addSearchHistory(const QString &tags);
    Q_INVOKABLE void saveMediaToDownloads(const QString &sourceUrl, const QString &postId, const QString &extHint = QString());

signals:
    void credentialsChanged(const QString &apiKey, const QString &userId);
    void settingsChanged();
    void historyChanged(const QStringList &history);
    void mediaSaved(const QString &savedPath);
    void mediaSaveFailed(const QString &reason);

private:
    void loadCredentials();
    void saveCredentials() const;
    QString credentialsFilePath() const;
    QString buildTargetFilePath(const QString &sourceUrl, const QString &postId, const QString &extHint) const;
    void finalizeSave(const QString &srcPath, const QString &targetPath, bool removeSource);

    SettingsManager *m_settings = nullptr;
    FavoritesManager *m_favorites = nullptr;
    MediaCache *m_mediaCache = nullptr;
    PlatformHelper *m_platformHelper = nullptr;
    QNetworkAccessManager m_nam;

    QString m_apiKey;
    QString m_userId;
};