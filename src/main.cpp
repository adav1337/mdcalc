// mdcalc — калькулятор в стиле Material 3 Expressive.
// Лаунчер задаёт app_id/иконку окна и грузит интерфейс из вшитых ресурсов.
#include <QDateTime>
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

    // Цветовая схема M3 (JSON): $MDCALC_SCHEME, иначе схема caelestia или illogical-impulse
    // (quickshell) — берётся та, что обновлялась позже. Если файлов нет — встроенные цвета.
    QString scheme = qEnvironmentVariable("MDCALC_SCHEME");
    if (scheme.isEmpty()) {
        QString state = qEnvironmentVariable("XDG_STATE_HOME");
        if (state.isEmpty())
            state = QDir::homePath() + "/.local/state";
        const QStringList candidates = {
            state + "/caelestia/scheme.json",
            state + "/quickshell/user/generated/colors.json", // illogical-impulse
        };
        QDateTime newest;
        for (const QString &path : candidates) {
            const QFileInfo fi(path);
            if (fi.exists() && (newest.isNull() || fi.lastModified() > newest)) {
                newest = fi.lastModified();
                scheme = path;
            }
        }
    }

    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty("schemePath", QFileInfo::exists(scheme) ? scheme : QString());
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    engine.load(QUrl("qrc:/mdcalc/Main.qml"));
    return app.exec();
}
