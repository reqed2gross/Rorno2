# CMakeList.txt: проект CMake для Rule34App; включите исходный код и определения,
# укажите здесь логику для конкретного проекта.
#

# Добавьте источник в исполняемый файл этого проекта.
add_executable (Rule34App "Rule34App.cpp" "Rule34App.h")

if (CMAKE_VERSION VERSION_GREATER 3.12)
  set_property(TARGET Rule34App PROPERTY CXX_STANDARD 20)
endif()

# TODO: Добавьте тесты и целевые объекты, если это необходимо.
