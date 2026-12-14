#include "SearchController.h"

#include <QRegularExpression>
#include <QVariantMap>

SearchController::SearchController(QObject *parent)
    : QObject(parent)
{
}

QString SearchController::blacklistRaw() const
{
    return m_blacklist.join(QStringLiteral(", "));
}

QStringList SearchController::blacklist() const
{
    return m_blacklist;
}

void SearchController::setBlacklist(const QStringList &tags)
{
    QStringList normalized;
    normalized.reserve(tags.size());
    for (const QString &rawTag : tags) {
        const QString clean = rawTag.trimmed().toLower();
        if (!clean.isEmpty() && !normalized.contains(clean)) {
            normalized.append(clean);
        }
    }

    if (m_blacklist == normalized) {
        return;
    }

    m_blacklist = normalized;
    emit blacklistChanged(m_blacklist);
}

void SearchController::setBlacklistFromRaw(const QString &raw)
{
    setBlacklist(parseTokens(raw));
}

QVariantList SearchController::filterVariantPosts(const QVariantList &source) const
{
    if (m_blacklist.isEmpty()) {
        return source;
    }

    QVariantList result;
    result.reserve(source.size());

    for (const QVariant &item : source) {
        const QVariantMap postMap = item.toMap();
        const QStringList tags = postTagsList(postMap);

        bool blocked = false;
        for (const QString &badTag : m_blacklist) {
            if (tags.contains(badTag)) {
                blocked = true;
                break;
            }
        }

        if (!blocked) {
            result.append(item);
        }
    }

    return result;
}

QStringList SearchController::parseTokens(const QString &raw)
{
    static const QRegularExpression splitter(QStringLiteral("[\\s,]+"));
    const QStringList parts = raw.split(splitter, Qt::SkipEmptyParts);
    QStringList out;
    out.reserve(parts.size());
    for (const QString &p : parts) {
        const QString t = p.trimmed().toLower();
        if (!t.isEmpty() && !out.contains(t)) {
            out.append(t);
        }
    }
    return out;
}

QStringList SearchController::postTagsList(const QVariantMap &postMap)
{
    static const QRegularExpression spaceSplit(QStringLiteral("\\s+"));
    const QVariant rawTags = postMap.value(QStringLiteral("tags"));

    if (rawTags.canConvert<QStringList>()) {
        const QStringList list = rawTags.toStringList();
        if (!list.isEmpty() && !(list.size() == 1 && list.first().contains(spaceSplit))) {
            QStringList out;
            for (const QString &t : list) {
                const QString clean = t.trimmed().toLower();
                if (!clean.isEmpty()) {
                    out.append(clean);
                }
            }
            return out;
        }
    }

    const QString joined = rawTags.toString().trimmed().toLower();
    if (joined.isEmpty()) {
        return {};
    }
    return joined.split(spaceSplit, Qt::SkipEmptyParts);
}