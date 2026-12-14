#pragma once

#include <QByteArray>
#include <QJsonDocument>
#include <QJsonParseError>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QObject>
#include <QPointer>
#include <QString>
#include <QVariantList>
#include <QVariantMap>

class Rule34Client : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)

public:
    explicit Rule34Client(QObject *parent = nullptr);

    bool busy() const;

public slots:
    void setCredentials(const QString &apiKey, const QString &userId);
    void fetchPosts(const QString &tags, int page = 0, int limit = 40);
    void fetchPostMeta(const QString &postId);
    void fetchTagSuggestions(const QString &prefix);
    void cancelRequests();

signals:
    void busyChanged(bool busy);
    void postsLoadedModels(const QVariantList &posts);
    void requestFailed(const QString &errorText);
    void postMetaLoaded(const QVariantMap &meta);
    void tagSuggestionsLoaded(const QVariantList &suggestions);

private slots:
    void onPostsReplyFinished(QNetworkReply *reply);
    void onMetaReplyFinished(QNetworkReply *reply, const QString &postId);
    void onAutocompleteReplyFinished(QNetworkReply *reply);

private:
    void setBusy(bool value);
    QVariantMap parsePostElement(const QVariantMap &rawMap) const;
    static QString normalizeMediaUrl(const QString &rawUrl);
    static QByteArray sanitizeJsonPayload(const QByteArray &raw);
    static bool parseJsonDocumentRobust(const QByteArray &raw, QJsonDocument &outDoc, QJsonParseError &outErr);

    QNetworkAccessManager m_nam;
    QPointer<QNetworkReply> m_activePostsReply;
    QPointer<QNetworkReply> m_activeAutocompleteReply;
    QString m_apiKey;
    QString m_userId;
    int m_activeMetaRequests = 0;
    bool m_busy = false;
};