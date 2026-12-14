#include "Rule34Client.h"

#include <QDebug>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonParseError>
#include <QRegularExpression>
#include <QUrl>
#include <QUrlQuery>

Rule34Client::Rule34Client(QObject *parent)
    : QObject(parent)
{
    m_nam.setTransferTimeout(15000);
}

bool Rule34Client::busy() const
{
    return m_busy;
}

void Rule34Client::setBusy(bool value)
{
    if (m_busy == value) {
        return;
    }
    m_busy = value;
    emit busyChanged(m_busy);
}

void Rule34Client::setCredentials(const QString &apiKey, const QString &userId)
{
    m_apiKey = apiKey.trimmed();
    m_userId = userId.trimmed();
}

void Rule34Client::cancelRequests()
{
    if (m_activePostsReply) {
        QNetworkReply *r = m_activePostsReply.data();
        m_activePostsReply.clear();
        r->abort();
        r->deleteLater();
    }

    if (m_activeAutocompleteReply) {
        QNetworkReply *r = m_activeAutocompleteReply.data();
        m_activeAutocompleteReply.clear();
        r->abort();
        r->deleteLater();
    }

    m_activeMetaRequests = 0;
    setBusy(false);
}

void Rule34Client::fetchPosts(const QString &tags, int page, int limit)
{
    if (m_activePostsReply) {
        QNetworkReply *prev = m_activePostsReply.data();
        m_activePostsReply.clear();
        prev->abort();
        prev->deleteLater();
    }

    const int safePage = qMax(0, page);
    const int safeLimit = qBound(1, limit, 100);

    QUrl url(QStringLiteral("https://api.rule34.xxx/index.php"));
    QUrlQuery query;
    query.addQueryItem(QStringLiteral("page"), QStringLiteral("dapi"));
    query.addQueryItem(QStringLiteral("s"), QStringLiteral("post"));
    query.addQueryItem(QStringLiteral("q"), QStringLiteral("index"));
    query.addQueryItem(QStringLiteral("json"), QStringLiteral("1"));
    query.addQueryItem(QStringLiteral("pid"), QString::number(safePage));
    query.addQueryItem(QStringLiteral("limit"), QString::number(safeLimit));
    if (!tags.trimmed().isEmpty()) {
        query.addQueryItem(QStringLiteral("tags"), tags.trimmed());
    }
    if (!m_apiKey.isEmpty() && !m_userId.isEmpty()) {
        query.addQueryItem(QStringLiteral("api_key"), m_apiKey);
        query.addQueryItem(QStringLiteral("user_id"), m_userId);
    }
    url.setQuery(query);

    QNetworkRequest req(url);
    req.setHeader(QNetworkRequest::UserAgentHeader, QStringLiteral("Rule34App-Rorno/1.0"));
    req.setRawHeader("Accept", "application/json, text/plain, */*");

    QNetworkReply *reply = m_nam.get(req);
    m_activePostsReply = reply;
    setBusy(true);

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        onPostsReplyFinished(reply);
    });
}

void Rule34Client::fetchPostMeta(const QString &postId)
{
    const QString cleanId = postId.trimmed();
    if (cleanId.isEmpty()) {
        return;
    }

    QUrl url(QStringLiteral("https://api.rule34.xxx/index.php"));
    QUrlQuery query;
    query.addQueryItem(QStringLiteral("page"), QStringLiteral("dapi"));
    query.addQueryItem(QStringLiteral("s"), QStringLiteral("post"));
    query.addQueryItem(QStringLiteral("q"), QStringLiteral("index"));
    query.addQueryItem(QStringLiteral("json"), QStringLiteral("1"));
    query.addQueryItem(QStringLiteral("id"), cleanId);
    if (!m_apiKey.isEmpty() && !m_userId.isEmpty()) {
        query.addQueryItem(QStringLiteral("api_key"), m_apiKey);
        query.addQueryItem(QStringLiteral("user_id"), m_userId);
    }
    url.setQuery(query);

    QNetworkRequest req(url);
    req.setHeader(QNetworkRequest::UserAgentHeader, QStringLiteral("Rule34App-Rorno/1.0"));
    req.setRawHeader("Accept", "application/json, text/plain, */*");

    ++m_activeMetaRequests;
    QNetworkReply *reply = m_nam.get(req);
    connect(reply, &QNetworkReply::finished, this, [this, reply, cleanId]() {
        onMetaReplyFinished(reply, cleanId);
    });
}

void Rule34Client::fetchTagSuggestions(const QString &prefix)
{
    if (m_activeAutocompleteReply) {
        QNetworkReply *prev = m_activeAutocompleteReply.data();
        m_activeAutocompleteReply.clear();
        prev->abort();
        prev->deleteLater();
    }

    const QString clean = prefix.trimmed();
    if (clean.isEmpty()) {
        emit tagSuggestionsLoaded(QVariantList{});
        return;
    }

    QUrl url(QStringLiteral("https://api.rule34.xxx/autocomplete.php"));
    QUrlQuery query;
    query.addQueryItem(QStringLiteral("q"), clean);
    url.setQuery(query);

    QNetworkRequest req(url);
    req.setHeader(QNetworkRequest::UserAgentHeader, QStringLiteral("Rule34App-Rorno/1.0"));
    req.setRawHeader("Accept", "application/json, text/plain, */*");

    QNetworkReply *reply = m_nam.get(req);
    m_activeAutocompleteReply = reply;

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        onAutocompleteReplyFinished(reply);
    });
}

QString Rule34Client::normalizeMediaUrl(const QString &rawUrl)
{
    QString u = rawUrl.trimmed();
    if (u.startsWith(QStringLiteral("//"))) {
        u.prepend(QStringLiteral("https:"));
    }
    return u;
}

QByteArray Rule34Client::sanitizeJsonPayload(const QByteArray &raw)
{
    QByteArray cleaned = raw;

    if (cleaned.startsWith("\xEF\xBB\xBF")) {
        cleaned.remove(0, 3);
    }

    QByteArray out;
    out.reserve(cleaned.size());
    bool inString = false;
    bool escaped = false;

    for (int i = 0; i < cleaned.size(); ++i) {
        const unsigned char ch = static_cast<unsigned char>(cleaned.at(i));
        if (escaped) {
            out.append(static_cast<char>(ch));
            escaped = false;
            continue;
        }
        if (inString && ch == '\\') {
            out.append('\\');
            escaped = true;
            continue;
        }
        if (ch == '"') {
            inString = !inString;
            out.append('"');
            continue;
        }
        if (inString && ch < 0x20) {
            if (ch == '\n') {
                out.append("\\n");
            } else if (ch == '\r') {
                out.append("\\r");
            } else if (ch == '\t') {
                out.append("\\t");
            } else {
                out.append("\\u00");
                const char hex[] = "0123456789abcdef";
                out.append(hex[(ch >> 4) & 0x0F]);
                out.append(hex[ch & 0x0F]);
            }
            continue;
        }
        out.append(static_cast<char>(ch));
    }

    QString str = QString::fromUtf8(out);
    str.replace(QRegularExpression(QStringLiteral(R"((?<![A-Za-z0-9_\"])-?NaN(?![A-Za-z0-9_\"])|(?<![A-Za-z0-9_\"])[+-]?Infinity(?![A-Za-z0-9_\"]))")),
                QStringLiteral("null"));

    const int arrIdx = str.indexOf(QLatin1Char('['));
    const int objIdx = str.indexOf(QLatin1Char('{'));
    int startIdx = -1;
    if (arrIdx >= 0 && objIdx >= 0) {
        startIdx = qMin(arrIdx, objIdx);
    } else if (arrIdx >= 0) {
        startIdx = arrIdx;
    } else if (objIdx >= 0) {
        startIdx = objIdx;
    }
    if (startIdx > 0) {
        str = str.mid(startIdx);
    }

    return str.trimmed().toUtf8();
}

bool Rule34Client::parseJsonDocumentRobust(const QByteArray &raw, QJsonDocument &outDoc, QJsonParseError &outErr)
{
    const QByteArray trimmed = raw.trimmed();
    if (trimmed.isEmpty()) {
        outErr.offset = 0;
        outErr.error = QJsonParseError::IllegalValue;
        return false;
    }

    outDoc = QJsonDocument::fromJson(trimmed, &outErr);
    if (outErr.error == QJsonParseError::NoError && !outDoc.isNull()) {
        return true;
    }

    const QByteArray sanitized = sanitizeJsonPayload(trimmed);
    if (sanitized.isEmpty()) {
        outErr.offset = 0;
        outErr.error = QJsonParseError::IllegalValue;
        return false;
    }

    QJsonParseError retryErr;
    const QJsonDocument retryDoc = QJsonDocument::fromJson(sanitized, &retryErr);
    if (retryErr.error == QJsonParseError::NoError && !retryDoc.isNull()) {
        outDoc = retryDoc;
        outErr = retryErr;
        return true;
    }

    outErr = retryErr;
    return false;
}

QVariantMap Rule34Client::parsePostElement(const QVariantMap &rawMap) const
{
    const QString idStr = rawMap.value(QStringLiteral("id")).toString().trimmed();
    const QString fileUrl = normalizeMediaUrl(rawMap.value(QStringLiteral("file_url")).toString());
    const QString previewUrl = normalizeMediaUrl(rawMap.value(QStringLiteral("preview_url")).toString());
    const QString sampleUrl = normalizeMediaUrl(rawMap.value(QStringLiteral("sample_url")).toString());
    const QString tags = rawMap.value(QStringLiteral("tags")).toString().trimmed();

    const int width = rawMap.value(QStringLiteral("width")).toInt();
    const int height = rawMap.value(QStringLiteral("height")).toInt();
    const int score = rawMap.value(QStringLiteral("score")).toInt();

    const QString lowerUrl = fileUrl.toLower();
    const bool isVideo = lowerUrl.endsWith(QStringLiteral(".mp4"))
                         || lowerUrl.endsWith(QStringLiteral(".webm"))
                         || lowerUrl.endsWith(QStringLiteral(".mov"));

    QVariantMap post;
    post.insert(QStringLiteral("id"), idStr);
    post.insert(QStringLiteral("fileUrl"), fileUrl);
    post.insert(QStringLiteral("previewUrl"), previewUrl.isEmpty() ? sampleUrl : previewUrl);
    post.insert(QStringLiteral("sampleUrl"), sampleUrl.isEmpty() ? fileUrl : sampleUrl);
    post.insert(QStringLiteral("tags"), tags);
    post.insert(QStringLiteral("width"), width);
    post.insert(QStringLiteral("height"), height);
    post.insert(QStringLiteral("score"), score);
    post.insert(QStringLiteral("isVideo"), isVideo);
    return post;
}

void Rule34Client::onPostsReplyFinished(QNetworkReply *reply)
{
    if (!reply) {
        return;
    }

    const bool isCurrent = (m_activePostsReply.data() == reply);
    if (isCurrent) {
        m_activePostsReply.clear();
    }

    const auto err = reply->error();
    const QString errStr = reply->errorString();
    const int httpStatus = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
    const QByteArray payload = reply->readAll();
    reply->deleteLater();

    if (isCurrent) {
        setBusy(false);
    }

    if (!isCurrent || err == QNetworkReply::OperationCanceledError) {
        return;
    }

    if (err != QNetworkReply::NoError) {
        emit requestFailed(errStr.isEmpty() ? QStringLiteral("Ошибка сети") : errStr);
        return;
    }

    if (payload.trimmed().isEmpty()) {
        emit postsLoadedModels(QVariantList{});
        return;
    }

    QJsonParseError parseErr;
    QJsonDocument doc;
    if (!parseJsonDocumentRobust(payload, doc, parseErr)) {
        const QString reason = parseErr.errorString().isEmpty()
        ? QStringLiteral("illegal value")
        : parseErr.errorString();
        const QString snippet = QString::fromUtf8(payload.left(240))
                                    .replace(QLatin1Char('\n'), QLatin1Char(' '))
                                    .replace(QLatin1Char('\r'), QLatin1Char(' '));
        qWarning().noquote() << "[Rule34Client] JSON parse error:" << reason
                             << "at offset" << parseErr.offset
                             << "HTTP" << httpStatus
                             << "payload snippet:" << snippet;
        emit requestFailed(QStringLiteral("Ошибка разбора ответа API: %1 (HTTP %2, pos %3)")
                               .arg(reason)
                               .arg(httpStatus)
                               .arg(parseErr.offset));
        return;
    }

    QVariantList posts;
    if (doc.isArray()) {
        const QJsonArray arr = doc.array();
        posts.reserve(arr.size());
        for (const QJsonValue &val : arr) {
            if (val.isObject()) {
                const QVariantMap parsed = parsePostElement(val.toObject().toVariantMap());
                if (!parsed.value(QStringLiteral("id")).toString().isEmpty()) {
                    posts.append(parsed);
                }
            }
        }
    } else if (doc.isObject()) {
        const QJsonObject obj = doc.object();
        const QJsonValue postVal = obj.value(QStringLiteral("post"));
        if (postVal.isArray()) {
            const QJsonArray arr = postVal.toArray();
            for (const QJsonValue &val : arr) {
                if (val.isObject()) {
                    const QVariantMap parsed = parsePostElement(val.toObject().toVariantMap());
                    if (!parsed.value(QStringLiteral("id")).toString().isEmpty()) {
                        posts.append(parsed);
                    }
                }
            }
        } else if (postVal.isObject()) {
            const QVariantMap parsed = parsePostElement(postVal.toObject().toVariantMap());
            if (!parsed.value(QStringLiteral("id")).toString().isEmpty()) {
                posts.append(parsed);
            }
        }
    }

    emit postsLoadedModels(posts);
}

void Rule34Client::onMetaReplyFinished(QNetworkReply *reply, const QString &postId)
{
    if (m_activeMetaRequests > 0) {
        --m_activeMetaRequests;
    }

    if (!reply) {
        return;
    }

    const auto err = reply->error();
    const QByteArray payload = reply->readAll();
    reply->deleteLater();

    if (err != QNetworkReply::NoError || payload.isEmpty()) {
        return;
    }

    QJsonParseError parseErr;
    QJsonDocument doc;
    if (!parseJsonDocumentRobust(payload, doc, parseErr)) {
        return;
    }

    QVariantMap meta;
    if (doc.isArray() && !doc.array().isEmpty() && doc.array().first().isObject()) {
        meta = parsePostElement(doc.array().first().toObject().toVariantMap());
    } else if (doc.isObject()) {
        const QJsonValue postVal = doc.object().value(QStringLiteral("post"));
        if (postVal.isArray() && !postVal.toArray().isEmpty() && postVal.toArray().first().isObject()) {
            meta = parsePostElement(postVal.toArray().first().toObject().toVariantMap());
        } else if (postVal.isObject()) {
            meta = parsePostElement(postVal.toObject().toVariantMap());
        }
    }

    if (meta.value(QStringLiteral("id")).toString().isEmpty() && !postId.isEmpty()) {
        meta.insert(QStringLiteral("id"), postId);
    }

    if (!meta.value(QStringLiteral("id")).toString().isEmpty()) {
        emit postMetaLoaded(meta);
    }
}

void Rule34Client::onAutocompleteReplyFinished(QNetworkReply *reply)
{
    if (!reply) {
        return;
    }

    const bool isCurrent = (m_activeAutocompleteReply.data() == reply);
    if (isCurrent) {
        m_activeAutocompleteReply.clear();
    }

    const auto err = reply->error();
    const QByteArray payload = reply->readAll();
    reply->deleteLater();

    if (!isCurrent || err == QNetworkReply::OperationCanceledError || err != QNetworkReply::NoError) {
        return;
    }

    QJsonParseError parseErr;
    QJsonDocument doc;
    if (!parseJsonDocumentRobust(payload, doc, parseErr) || !doc.isArray()) {
        return;
    }

    QVariantList out;
    for (const QJsonValue &val : doc.array()) {
        if (val.isObject()) {
            const QJsonObject obj = val.toObject();
            QVariantMap item;
            item.insert(QStringLiteral("label"), obj.value(QStringLiteral("label")).toString());
            item.insert(QStringLiteral("value"), obj.value(QStringLiteral("value")).toString());
            out.append(item);
        } else if (val.isString()) {
            const QString s = val.toString();
            QVariantMap item;
            item.insert(QStringLiteral("label"), s);
            item.insert(QStringLiteral("value"), s);
            out.append(item);
        }
    }

    emit tagSuggestionsLoaded(out);
}