#pragma once

#include <QObject>
#include <QString>
#include <QStringList>
#include <QVariantList>

class SearchController : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString blacklistRaw READ blacklistRaw WRITE setBlacklistFromRaw NOTIFY blacklistChanged)
    Q_PROPERTY(QStringList blacklist READ blacklist WRITE setBlacklist NOTIFY blacklistChanged)

public:
    explicit SearchController(QObject *parent = nullptr);

    QString blacklistRaw() const;
    QStringList blacklist() const;

public slots:
    void setBlacklist(const QStringList &tags);
    void setBlacklistFromRaw(const QString &raw);
    QVariantList filterVariantPosts(const QVariantList &source) const;

signals:
    void blacklistChanged(const QStringList &tags);

private:
    static QStringList parseTokens(const QString &raw);
    static QStringList postTagsList(const QVariantMap &postMap);

    QStringList m_blacklist;
};