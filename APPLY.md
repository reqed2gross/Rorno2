# Применение (D:/source/repos/Rule34App)

## 1. Удалить из проекта
- android/build.gradle            (перекрывал шаблон Qt -> нет assembleDebug и Java-классов Qt -> ClassNotFoundException)
- android/res/network_security_config.xml   (дубликат в корне res/ — недопустим)
- android/res/values/styles.xml  (не используется)
- папку out/build/<android-kit>/ целиком (в т.ч. android-build/) — пересоздать конфигурацию
- (необязательно) вложенную папку Rule34App/Rule34App/ — мусор шаблона VS

## 2. Заменить/добавить файлы из этого архива (пути те же)
CMakeLists.txt
android/AndroidManifest.xml
android/res/xml/network_security_config.xml
android/res/values/strings.xml
src/PlatformHelper.h, src/PlatformHelper.cpp
src/appcontroller.h, src/appcontroller.cpp
qml/Main.qml, qml/WelcomeView.qml, qml/InfoDialog.qml
В android/ остаются только: AndroidManifest.xml, res/ (mipmap-*, values/strings.xml, xml/network_security_config.xml).
НЕ создавать там build.gradle / settings.gradle / gradle.properties — их генерирует Qt из templates.

## 3. Qt Creator
Kit: Android Qt 6.12.1 Clang arm64-v8a; JDK 17+, Gradle 9.5.1 (Qt шаблон: AGP 9.2.1), Android SDK platform 34 + build-tools и NDK, которые предлагает Qt Creator.
Projects -> Build Steps -> Build Android APK: Minimum SDK 26, Target SDK 34. Build -> Run на ZY22F3GT3D (USB-отладка).
