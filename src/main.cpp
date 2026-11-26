// mdcalc — калькулятор в стиле Material 3 Expressive.
// Лаунчер задаёт app_id/иконку окна и грузит интерфейс из вшитых ресурсов.
#include <QDir>
#include <QFileInfo>
#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQmlContext>

int main(int argc, char *argv[])
{
    // нужно, чтобы QML мог читать файл цветовой схемы
    qputenv("QML_XHR_ALLOW_FILE_READ", "1");

    QGuiApplication app(argc, argv);
    app.setApplicationName("mdcalc");
    app.setApplicationVersion(MDCALC_VERSION);
    app.setDesktopFileName("mdcalc");
    app.setWindowIcon(QIcon::fromTheme("accessories-calculator"));

    // Цветовая схема M3 (JSON с объектом "colours"): $MDCALC_SCHEME или схема caelestia.
    // Если файла нет — используются встроенные цвета.
    QString scheme = qEnvironmentVariable("MDCALC_SCHEME");
    if (scheme.isEmpty())
        scheme = QDir::homePath() + "/.local/state/caelestia/scheme.json";

    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty("schemePath", QFileInfo::exists(scheme) ? scheme : QString());
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    engine.load(QUrl("qrc:/mdcalc/Main.qml"));
    return app.exec();
}
