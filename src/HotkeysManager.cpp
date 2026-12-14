#include "HotkeysManager.h"

HotkeysManager::HotkeysManager(QObject *parent)
    : QObject(parent)
{
}

QString HotkeysManager::helpSectionText() const
{
    return QStringLiteral(
        "Сенсорное управление и навигация (Android):\n"
        "• Свайп влево/вправо или кнопки ◀ / ▶ — переключение постов в ленте\n"
        "• Вертикальный скролл (Flickable) — прокрутка ленты и панелей\n"
        "• Нажатие на пост — открытие полноэкранного просмотра\n"
        "• Двойное нажатие / кнопки -5s / +5s — перемотка видео\n"
        "• Кнопка ♥ — добавить/удалить из избранного\n"
        "• Кнопка 💾 — сохранить медиафайл в папку загрузок"
        );
}