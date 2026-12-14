#pragma once

#include <QObject>
#include <QString>

class MediaCache : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString rootDir READ rootDir CONSTANT)
    Q_PROPERTY(qint64 totalSizeBytes READ totalSizeBytes NOTIFY cacheChanged)

public:
    explicit MediaCache(const QString &rootDir, QObject *parent = nullptr);

    QString rootDir() const;
    qint64 totalSizeBytes() const;

    Q_INVOKABLE QString pathForUrl(const QString &url) const;
    Q_INVOKABLE bool contains(const QString &url) const;
    Q_INVOKABLE void clearCache();

    void recalculateSize();

signals:
    void cacheChanged(qint64 newSizeBytes);

private:
    QString m_rootDir;
    qint64 m_totalSizeBytes = 0;
};