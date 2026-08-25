pragma Singleton
import QtQuick
import Quickshell.Io

Process {
    id: runner

    function run(command) {
        runner.command = command;
        runner.startDetached();
    }

    function restart(process) {
        process.running = false;
        process.running = true;
    }
}
