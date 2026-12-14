#include "FavoritesManager.h"

#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>

FavoritesManager::FavoritesManager(const QString &storageDir, QObject *parent)
    : QObject(parent)
    , m_storageDir(storageDir)
{
    QDir().mkpath(m_storageDir);
    load();
}

bool FavoritesManager::isFavorite(const QString &postId) const
{
    return m_favorites.contains(postId.trimmed());
}

void FavoritesManager::setFavorite(const QString &postId, bool favorite)
{
    const QString id = postId.trimmed();
    if (id.isEmpty()) {
        return;
    }

    const int existingIndex = m_favorites.indexOf(id);
    bool changed = false;

    if (favorite && existingIndex < 0) {
        m_favorites.prepend(id);
        changed = true;
    } else if (!favorite && existingIndex >= 0) {
        m_favorites.removeAt(existingIndex);
        m_meta.remove(id);
        changed = true;
    }

    if (changed) {
        save();
        emit favoritesUpdated(m_favorites);
    }
}

void FavoritesManager::toggleFavorite(const QString &postId)
{
    const QString id = postId.trimmed();
    if (id.isEmpty()) {
        return;
    }
    setFavorite(id, !isFavorite(id));
}

QStringList FavoritesManager::allFavorites() const
{
    return m_favorites;
}

QVariantMap FavoritesManager::sanitizeMeta(const QVariantMap &post)
{
    QVariantMap m;
    m.insert(QStringLiteral("previewUrl"), post.value(QStringLiteral("previewUrl")).toString());
    m.insert(QStringLiteral("fileUrl"), post.value(QStringLiteral("fileUrl")).toString());
    m.insert(QStringLiteral("tags"), post.value(QStringLiteral("tags")).toString());
    m.insert(QStringLiteral("width"), post.value(QStringLiteral("width")).toInt());
    m.insert(QStringLiteral("height"), post.value(QStringLiteral("height")).toInt());
    m.insert(QStringLiteral("isVideo"), post.value(QStringLiteral("isVideo")).toBool());
    return m;
}

void FavoritesManager::toggleFavoritePost(const QVariantMap &post)
{
    const QString id = post.value(QStringLiteral("id")).toString().trimmed();
    if (id.isEmpty()) {
        return;
    }
    if (isFavorite(id)) {
        setFavorite(id, false);
        return;
    }
    const QVariantMap meta = sanitizeMeta(post);
    if (!meta.value(QStringLiteral("fileUrl")).toString().isEmpty()) {
        m_meta.insert(id, meta);
    }
    setFavorite(id, true);
}

void FavoritesManager::setPostMeta(const QVariantMap &post)
{
    const QString id = post.value(QStringLiteral("id")).toString().trimmed();
    if (id.isEmpty() || !m_favorites.contains(id)) {
        return;
    }
    const QVariantMap meta = sanitizeMeta(post);
    if (meta.value(QStringLiteral("fileUrl")).toString().isEmpty() || m_meta.value(id) == meta) {
        return;
    }
    m_meta.insert(id, meta);
    save();
    emit favoritesUpdated(m_favorites);
}

QStringList FavoritesManager::idsMissingMeta() const
{
    QStringList missing;
    for (const QString &id : m_favorites) {
        const QVariantMap meta = m_meta.value(id);
        if (meta.value(QStringLiteral("fileUrl")).toString().isEmpty()) {
            missing.append(id);
        }
    }
    return missing;
}

QVariantList FavoritesManager::favoritePosts() const
{
    QVariantList list;
    list.reserve(m_favorites.size());
    for (const QString &id : m_favorites) {
        QVariantMap m = sanitizeMeta(m_meta.value(id));
        m.insert(QStringLiteral("id"), id);
        list.append(m);
    }
    return list;
}

QString FavoritesManager::filePath() const
{
    return QDir(m_storageDir).filePath(QStringLiteral("favorites.json"));
}

void FavoritesManager::load()
{
    m_favorites.clear();
    m_meta.clear();
    QFile file(filePath());
    if (!file.open(QIODevice::ReadOnly)) {
        return;
    }

    const QJsonDocument doc = QJsonDocument::fromJson(file.readAll());
    if (!doc.isObject()) {
        return;
    }

    const QJsonObject root = doc.object();
    const QJsonArray arr = root.value(QStringLiteral("favorites")).toArray();
    for (const QJsonValue &val : arr) {
        const QString id = val.toString().trimmed();
        if (!id.isEmpty() && !m_favorites.contains(id)) {
            m_favorites.append(id);
        }
    }

    const QJsonObject posts = root.value(QStringLiteral("posts")).toObject();
    for (const QString &id : m_favorites) {
        if (posts.contains(id)) {
            m_meta.insert(id, sanitizeMeta(posts.value(id).toObject().toVariantMap()));
        }
    }
}

void FavoritesManager::save() const
{
    QDir().mkpath(m_storageDir);
    QJsonArray arr;
    QJsonObject posts;
    for (const QString &id : m_favorites) {
        arr.append(id);
        if (m_meta.contains(id)) {
            posts.insert(id, QJsonObject::fromVariantMap(m_meta.value(id)));
        }
    }

    QJsonObject root;
    root.insert(QStringLiteral("favorites"), arr);
    root.insert(QStringLiteral("posts"), posts);

    QFile file(filePath());
    if (file.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
        file.write(QJsonDocument(root).toJson(QJsonDocument::Indented));
    }
}
