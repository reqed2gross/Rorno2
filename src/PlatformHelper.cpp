#include "PlatformHelper.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QMimeDatabase>
#include <QStandardPaths>

#if defined(Q_OS_ANDROID)
#include <QCoreApplication>
#include <QJniEnvironment>
#include <QJniObject>
#endif

PlatformHelper::PlatformHelper(QObject *parent)
    : QObject(parent)
{
    QDir().mkpath(appDataDir());
    QDir().mkpath(cacheDir());
    QDir().mkpath(downloadsDir());
    QDir().mkpath(favoritesMediaDir());
}

bool PlatformHelper::isAndroid() const
{
#if defined(Q_OS_ANDROID)
    return true;
#else
    return false;
#endif
}

QString PlatformHelper::appDataDir() const
{
    QString base = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    if (base.isEmpty()) {
        base = QDir::homePath() + QStringLiteral("/.rorno");
    }
    return QDir::cleanPath(base);
}

QString PlatformHelper::cacheDir() const
{
    QString base = QStandardPaths::writableLocation(QStandardPaths::CacheLocation);
    if (base.isEmpty()) {
        base = appDataDir() + QStringLiteral("/cache");
    }
    return QDir::cleanPath(base + QStringLiteral("/media_cache"));
}

QString PlatformHelper::downloadsDir() const
{
#if defined(Q_OS_ANDROID)
    // Приватная папка приложения (всегда доступна на запись).
    // В публичный Download/Rorno файлы публикуются через publishToDownloads().
    return QDir::cleanPath(appDataDir() + QStringLiteral("/downloads/Rorno"));
#else
    const QString dl = QStandardPaths::writableLocation(QStandardPaths::DownloadLocation);
    if (!dl.isEmpty()) {
        return QDir::cleanPath(dl + QStringLiteral("/Rorno"));
    }
    return QDir::cleanPath(appDataDir() + QStringLiteral("/downloads/Rorno"));
#endif
}

QString PlatformHelper::favoritesMediaDir() const
{
    return QDir::cleanPath(appDataDir() + QStringLiteral("/favorites_media"));
}

QString PlatformHelper::publicDownloadsLabel() const
{
#if defined(Q_OS_ANDROID)
    return QStringLiteral("Download/Rorno");
#else
    return downloadsDir();
#endif
}

QString PlatformHelper::publishToDownloads(const QString &srcPath, const QString &displayName, QString *errorOut) const
{
    auto fail = [errorOut](const QString &msg) {
        if (errorOut) {
            *errorOut = msg;
        }
        return QString();
    };

#if defined(Q_OS_ANDROID)
    if (!QFileInfo::exists(srcPath)) {
        return fail(QStringLiteral("Исходный файл не найден"));
    }

    // API < 29: публичная запись требует runtime-разрешения, поэтому оставляем файл
    // в папке приложения (Android/data/<package>/files/…).
    if (QNativeInterface::QAndroidApplication::sdkVersion() < 29) {
        const QString target = QDir(downloadsDir()).filePath(displayName);
        QFile::remove(target);
        if (QFile::copy(srcPath, target)) {
            return target;
        }
        return fail(QStringLiteral("Не удалось скопировать файл"));
    }

    QJniEnvironment env;
    const QJniObject context = QNativeInterface::QAndroidApplication::context();
    if (!context.isValid()) {
        return fail(QStringLiteral("Нет Android-контекста"));
    }

    const QString mime = QMimeDatabase().mimeTypeForFile(displayName, QMimeDatabase::MatchExtension).name();

    QJniObject resolver = context.callObjectMethod("getContentResolver",
                                                   "()Landroid/content/ContentResolver;");
    QJniObject values("android/content/ContentValues");
    if (!resolver.isValid() || !values.isValid()) {
        env.checkAndClearExceptions();
        return fail(QStringLiteral("ContentResolver недоступен"));
    }

    auto put = [&values](const char *key, const QString &val) {
        values.callMethod<void>("put",
                                "(Ljava/lang/String;Ljava/lang/String;)V",
                                QJniObject::fromString(QString::fromLatin1(key)).object<jstring>(),
                                QJniObject::fromString(val).object<jstring>());
    };
    put("_display_name", displayName);
    put("mime_type", mime.isEmpty() ? QStringLiteral("application/octet-stream") : mime);
    put("relative_path", QStringLiteral("Download/Rorno"));

    QJniObject collection = QJniObject::callStaticObjectMethod(
        "android/provider/MediaStore$Downloads",
        "getContentUri",
        "(Ljava/lang/String;)Landroid/net/Uri;",
        QJniObject::fromString(QStringLiteral("external_primary")).object<jstring>());

    QJniObject uri = resolver.callObjectMethod("insert",
                                               "(Landroid/net/Uri;Landroid/content/ContentValues;)Landroid/net/Uri;",
                                               collection.object(),
                                               values.object());
    if (env.checkAndClearExceptions() || !uri.isValid()) {
        return fail(QStringLiteral("MediaStore отклонил создание файла"));
    }

    auto removeUri = [&]() {
        resolver.callMethod<jint>("delete",
                                  "(Landroid/net/Uri;Ljava/lang/String;[Ljava/lang/String;)I",
                                  uri.object(),
                                  jstring(nullptr),
                                  jobjectArray(nullptr));
        env.checkAndClearExceptions();
    };

    QJniObject pfd = resolver.callObjectMethod("openFileDescriptor",
                                               "(Landroid/net/Uri;Ljava/lang/String;)Landroid/os/ParcelFileDescriptor;",
                                               uri.object(),
                                               QJniObject::fromString(QStringLiteral("w")).object<jstring>());
    if (env.checkAndClearExceptions() || !pfd.isValid()) {
        removeUri();
        return fail(QStringLiteral("Не удалось открыть файл для записи"));
    }

    const jint fd = pfd.callMethod<jint>("detachFd");
    QFile out;
    if (!out.open(fd, QIODevice::WriteOnly, QFile::AutoCloseHandle)) {
        removeUri();
        return fail(QStringLiteral("Не удалось открыть дескриптор файла"));
    }

    QFile in(srcPath);
    bool ok = in.open(QIODevice::ReadOnly);
    if (ok) {
        constexpr qint64 kChunk = 1 << 20;
        while (!in.atEnd()) {
            const QByteArray chunk = in.read(kChunk);
            if (chunk.isEmpty() || out.write(chunk) != chunk.size()) {
                ok = false;
                break;
            }
        }
    }
    out.flush();
    out.close();
    in.close();

    if (!ok) {
        removeUri();
        return fail(QStringLiteral("Ошибка записи файла"));
    }

    return QStringLiteral("Download/Rorno/") + displayName;
#else
    Q_UNUSED(srcPath)
    Q_UNUSED(displayName)
    return fail(QStringLiteral("Доступно только на Android"));
#endif
}
