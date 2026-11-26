cmake_minimum_required(VERSION 3.21)
project(mdcalc VERSION 1.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.7 REQUIRED COMPONENTS Gui Qml Quick)
qt_standard_project_setup()

qt_add_executable(mdcalc src/main.cpp)
target_compile_definitions(mdcalc PRIVATE MDCALC_VERSION="${PROJECT_VERSION}")

qt_add_resources(mdcalc "ui" PREFIX "/mdcalc" BASE qml
    FILES qml/Main.qml qml/Key.qml)
qt_add_resources(mdcalc "font" PREFIX "/mdcalc" BASE fonts
    FILES fonts/GoogleSansFlex.ttf)

target_link_libraries(mdcalc PRIVATE Qt6::Gui Qt6::Qml Qt6::Quick)

include(GNUInstallDirs)
configure_file(mdcalc.desktop.in mdcalc.desktop @ONLY)
install(TARGETS mdcalc RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
install(FILES ${CMAKE_CURRENT_BINARY_DIR}/mdcalc.desktop
        DESTINATION ${CMAKE_INSTALL_DATADIR}/applications)
