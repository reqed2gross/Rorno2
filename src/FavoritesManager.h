#pragma once

#include <QHash>
#include <QObject>
#include <QString>
#include <QStringList>
#include <QVariantList>
#include <QVariantMap>

class FavoritesManager : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QStringList favorites READ allFavorites NOTIFY favoritesUpdated)
    // Избранное с данными постов (id, previewUrl, fileUrl, tags, isVideo, width, height)
    Q_PROPERTY(QVariantList favoritePosts READ favoritePosts NOTIFY favoritesUpdated)

public:
    explicit FavoritesManager(const QString &storageDir, QObject *parent = nullptr);

    Q_INVOKABLE bool isFavorite(const QString &postId) const;
    Q_INVOKABLE void setFavorite(const QString &postId, bool favorite);
    Q_INVOKABLE void toggleFavorite(const QString &postId);
    Q_INVOKABLE QStringList allFavorites() const;

    // Переключает избранное и запоминает данные поста для превью
    Q_INVOKABLE void toggleFavoritePost(const QVariantMap &post);
    // Дописывает данные поста для уже добавленного в избранное id
    Q_INVOKABLE void setPostMeta(const QVariantMap &post);
    // id избранных постов, для которых ещё нет данных превью
    Q_INVOKABLE QStringList idsMissingMeta() const;
    QVariantList favoritePosts() const;

signals:
    void favoritesUpdated(const QStringList &favorites);

private:
    QString filePath() const;
    void load();
    void save() const;
    static QVariantMap sanitizeMeta(const QVariantMap &post);

    QString m_storageDir;
    QStringList m_favorites;
    QHash<QString, QVariantMap> m_meta;
};
