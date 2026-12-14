#include "appcontroller.h"

#include "FavoritesManager.h"
#include "MediaCache.h"
#include "PlatformHelper.h"
#include "SettingsManager.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QPointer>
#include <QSharedPointer>
#include <QThread>
#include <QUrl>

AppController::AppController(SettingsManager *settings,
                             FavoritesManager *favorites,
                             MediaCache *mediaCache,
                             PlatformHelper *platformHelper,
                             QObject *parent)
    : QObject(parent)
    , m_settings(settings)
    , m_favorites(favorites)
    , m_mediaCache(mediaCache)
    , m_platformHelper(platformHelper)
{
    loadCredentials();

    if (m_settings) {
        connect(m_settings, &SettingsManager::settingsChanged, this, [this]() {
            emit settingsChanged();
            emit historyChanged(m_settings->searchHistory());
        });
    }
}

QString AppController::apiKey() const
{
    return m_apiKey;
}

void AppController::setApiKey(const QString &key)
{
    const QString clean = key.trimmed();
    if (m_apiKey == clean) {
        return;
    }
    m_apiKey = clean;
    saveCredentials();
    emit credentialsChanged(m_apiKey, m_userId);
}

QString AppController::userId() const
{
    return m_userId;
}

void AppController::setUserId(const QString &id)
{
    const QString clean = id.trimmed();
    if (m_userId == clean) {
        return;
    }
    m_userId = clean;
    saveCredentials();
    emit credentialsChanged(m_apiKey, m_userId);
}

bool AppController::hasCredentials() const
{
    return !m_apiKey.trimmed().isEmpty() && !m_userId.trimmed().isEmpty();
}

QString AppController::cacheRootPath() const
{
    if (m_mediaCache) {
        return m_mediaCache->rootDir();
    }
    return m_platformHelper ? m_platformHelper->cacheDir() : QString();
}

QString AppController::downloadsPath() const
{
    if (!m_platformHelper) {
        return QString();
    }
    // На Android всегда приватная папка приложения; публикация идёт через MediaStore.
    if (m_platformHelper->isAndroid()) {
        return m_platformHelper->downloadsDir();
    }
    if (m_settings && !m_settings->downloadDir().trimmed().isEmpty()) {
        return m_settings->downloadDir().trimmed();
    }
    return m_platformHelper->downloadsDir();
}

bool AppController::darkTheme() const
{
    return m_settings ? m_settings->darkTheme() : true;
}

void AppController::setDarkTheme(bool dark)
{
    if (!m_settings) return;
    m_settings->setThemeAndDark(dark ? QStringLiteral("Midnight") : QStringLiteral("Daylight"), dark);
}

bool AppController::loopVideos() const
{
    return m_settings ? m_settings->loopVideos() : true;
}

void AppController::setLoopVideos(bool loop)
{
    if (!m_settings) return;
    m_settings->setLoopVideos(loop);
}

bool AppController::startMuted() const
{
    return m_settings ? m_settings->startMuted() : false;
}

void AppController::setStartMuted(bool muted)
{
    if (!m_settings) return;
    m_settings->setStartMuted(muted);
}

int AppController::volumePercent() const
{
    return m_settings ? m_settings->lastVolumePercent() : 80;
}

void AppController::setVolumePercent(int vol)
{
    if (!m_settings) return;
    m_settings->setLastVolumePercent(qBound(0, vol, 100));
}

int AppController::pageLimit() const
{
    return m_settings ? m_settings->pageLimit() : 40;
}

void AppController::setPageLimit(int limit)
{
    if (!m_settings) return;
    m_settings->setPageLimit(limit);
}

bool AppController::skipWelcome() const
{
    return m_settings ? m_settings->skipWelcomeScreen() : false;
}

void AppController::setSkipWelcome(bool skip)
{
    if (!m_settings) return;
    m_settings->setSkipWelcomeScreen(skip);
}

QStringList AppController::searchHistory() const
{
    return m_settings ? m_settings->searchHistory() : QStringList();
}

void AppController::setCredentials(const QString &apiKey, const QString &userId)
{
    const QString k = apiKey.trimmed();
    const QString u = userId.trimmed();
    if (m_apiKey == k && m_userId == u) {
        return;
    }
    m_apiKey = k;
    m_userId = u;
    saveCredentials();
    emit credentialsChanged(m_apiKey, m_userId);
}

void AppController::addSearchHistory(const QString &tags)
{
    if (!m_settings) return;
    m_settings->addSearchHistory(tags);
    emit historyChanged(m_settings->searchHistory());
}

void AppController::saveMediaToDownloads(const QString &sourceUrl, const QString &postId, const QString &extHint)
{
    const QString trimmedUrl = sourceUrl.trimmed();
    if (trimmedUrl.isEmpty()) {
        emit mediaSaveFailed(QStringLiteral("Пустой URL медиафайла"));
        return;
    }

    const QString targetDir = downloadsPath();
    QDir().mkpath(targetDir);
    const QString targetPath = buildTargetFilePath(trimmedUrl, postId, extHint);

    if (m_mediaCache && m_mediaCache->contains(trimmedUrl)) {
        finalizeSave(m_mediaCache->pathForUrl(trimmedUrl), targetPath, false);
        return;
    }

    // Потоковая загрузка во временный файл: без накопления всего видео в памяти и без фризов UI.
    const QString tmpPath = targetPath + QStringLiteral(".part");
    auto file = QSharedPointer<QFile>::create(tmpPath);
    if (!file->open(QIODevice::WriteOnly | QIODevice::Truncate)) {
        emit mediaSaveFailed(QStringLiteral("Не удалось открыть файл для записи: %1").arg(tmpPath));
        return;
    }

    QNetworkRequest req((QUrl(trimmedUrl)));
    req.setHeader(QNetworkRequest::UserAgentHeader, QStringLiteral("RornoAndroid/1.0"));
    req.setTransferTimeout(30000);

    QNetworkReply *reply = m_nam.get(req);
    connect(reply, &QNetworkReply::readyRead, this, [reply, file]() {
        file->write(reply->readAll());
    });
    connect(reply, &QNetworkReply::finished, this, [this, reply, file, tmpPath, targetPath]() {
        file->write(reply->readAll());
        file->close();
        const QNetworkReply::NetworkError err = reply->error();
        const QString errStr = reply->errorString();
        reply->deleteLater();

        if (err != QNetworkReply::NoError) {
            QFile::remove(tmpPath);
            emit mediaSaveFailed(errStr);
            return;
        }
        if (QFileInfo(tmpPath).size() <= 0) {
            QFile::remove(tmpPath);
            emit mediaSaveFailed(QStringLiteral("Файл пуст"));
            return;
        }
        finalizeSave(tmpPath, targetPath, true);
    });
}

void AppController::finalizeSave(const QString &srcPath, const QString &targetPath, bool removeSource)
{
    const QString fileName = QFileInfo(targetPath).fileName();

    if (m_platformHelper && m_platformHelper->isAndroid()) {
        // Копирование в MediaStore (Download/Rorno) — в рабочем потоке, чтобы не блокировать UI.
        QPointer<AppController> self(this);
        PlatformHelper *helper = m_platformHelper;
        QThread *worker = QThread::create([self, helper, srcPath, fileName, removeSource]() {
            QString err;
            const QString saved = helper->publishToDownloads(srcPath, fileName, &err);
            if (removeSource) {
                QFile::remove(srcPath);
            }
            if (!self) {
                return;
            }
            QMetaObject::invokeMethod(self.data(), [self, saved, err]() {
                if (!self) {
                    return;
                }
                if (saved.isEmpty()) {
                    emit self->mediaSaveFailed(err.isEmpty() ? QStringLiteral("Не удалось сохранить файл") : err);
                } else {
                    emit self->mediaSaved(saved);
                }
            }, Qt::QueuedConnection);
        });
        connect(worker, &QThread::finished, worker, &QObject::deleteLater);
        worker->start();
        return;
    }

    if (QFile::exists(targetPath)) {
        QFile::remove(targetPath);
    }
    const bool ok = removeSource ? QFile::rename(srcPath, targetPath) : QFile::copy(srcPath, targetPath);
    if (!ok) {
        if (removeSource) {
            QFile::remove(srcPath);
        }
        emit mediaSaveFailed(QStringLiteral("Не удалось записать файл: %1").arg(targetPath));
        return;
    }
    if (m_mediaCache) {
        m_mediaCache->recalculateSize();
    }
    emit mediaSaved(targetPath);
}

void AppController::loadCredentials()
{
    QFile file(credentialsFilePath());
    if (!file.open(QIODevice::ReadOnly)) {
        return;
    }
    const QJsonDocument doc = QJsonDocument::fromJson(file.readAll());
    if (!doc.isObject()) {
        return;
    }
    const QJsonObject obj = doc.object();
    m_apiKey = obj.value(QStringLiteral("apiKey")).toString().trimmed();
    m_userId = obj.value(QStringLiteral("userId")).toString().trimmed();
}

void AppController::saveCredentials() const
{
    const QString path = credentialsFilePath();
    QDir().mkpath(QFileInfo(path).absolutePath());

    QJsonObject obj;
    obj.insert(QStringLiteral("apiKey"), m_apiKey);
    obj.insert(QStringLiteral("userId"), m_userId);

    QFile file(path);
    if (file.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
        file.write(QJsonDocument(obj).toJson(QJsonDocument::Indented));
    }
}

QString AppController::credentialsFilePath() const
{
    const QString base = m_platformHelper ? m_platformHelper->appDataDir() : QDir::currentPath();
    return QDir(base).filePath(QStringLiteral("credentials.json"));
}

QString AppController::buildTargetFilePath(const QString &sourceUrl, const QString &postId, const QString &extHint) const
{
    QString ext = extHint.trimmed().toLower();
    if (!ext.isEmpty() && !ext.startsWith(QLatin1Char('.'))) {
        ext.prepend(QLatin1Char('.'));
    }

    if (ext.isEmpty()) {
        const QString urlPath = QUrl(sourceUrl).path().toLower();
        const int dotPos = urlPath.lastIndexOf(QLatin1Char('.'));
        if (dotPos >= 0 && dotPos + 1 < urlPath.size()) {
            const QString candidate = urlPath.mid(dotPos);
            if (candidate.size() <= 6 && !candidate.contains(QLatin1Char('/'))) {
                ext = candidate;
            }
        }
    }
    if (ext.isEmpty()) {
        ext = QStringLiteral(".jpg");
    }

    const QString cleanId = postId.trimmed().isEmpty() ? QStringLiteral("media") : postId.trimmed();
    return QDir(downloadsPath()).filePath(QStringLiteral("rorno_%1%2").arg(cleanId, ext));
}