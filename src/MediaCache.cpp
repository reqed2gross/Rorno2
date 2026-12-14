#include "MediaCache.h"

#include <QCryptographicHash>
#include <QDir>
#include <QDirIterator>
#include <QFileInfo>
#include <QUrl>

MediaCache::MediaCache(const QString &rootDir, QObject *parent)
    : QObject(parent)
    , m_rootDir(rootDir)
{
    QDir().mkpath(m_rootDir);
    recalculateSize();
}

QString MediaCache::rootDir() const
{
    return m_rootDir;
}

qint64 MediaCache::totalSizeBytes() const
{
    return m_totalSizeBytes;
}

QString MediaCache::pathForUrl(const QString &url) const
{
    const QByteArray hash = QCryptographicHash::hash(url.toUtf8(), QCryptographicHash::Sha256).toHex();
    const QString pathPart = QUrl(url).path().toLower();
    QString ext;
    const int dotIdx = pathPart.lastIndexOf(QLatin1Char('.'));
    if (dotIdx >= 0 && dotIdx + 1 < pathPart.size()) {
        const QString rawExt = pathPart.mid(dotIdx + 1);
        if (rawExt.size() <= 5 && !rawExt.contains(QLatin1Char('/'))) {
            ext = QLatin1Char('.') + rawExt;
        }
    }
    return QDir(m_rootDir).filePath(QString::fromLatin1(hash) + ext);
}

bool MediaCache::contains(const QString &url) const
{
    if (url.trimmed().isEmpty()) {
        return false;
    }
    const QFileInfo fi(pathForUrl(url));
    return fi.exists() && fi.isFile() && fi.size() > 0;
}

void MediaCache::clearCache()
{
    QDir dir(m_rootDir);
    if (!dir.exists()) {
        return;
    }

    QDirIterator it(m_rootDir, QDir::Files | QDir::NoDotAndDotDot, QDirIterator::Subdirectories);
    while (it.hasNext()) {
        it.next();
        QFile::remove(it.filePath());
    }

    recalculateSize();
}

void MediaCache::recalculateSize()
{
    qint64 total = 0;
    QDirIterator it(m_rootDir, QDir::Files | QDir::NoDotAndDotDot, QDirIterator::Subdirectories);
    while (it.hasNext()) {
        it.next();
        total += it.fileInfo().size();
    }

    if (m_totalSizeBytes != total) {
        m_totalSizeBytes = total;
        emit cacheChanged(m_totalSizeBytes);
    }
}