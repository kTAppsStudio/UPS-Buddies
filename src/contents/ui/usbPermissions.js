function bashCommand(scriptUrl, action) {
    const path = decodeURIComponent(scriptUrl.toString().replace(/^file:\/\//, ""))
    const quoted = "'" + path.replace(/'/g, "'\\''") + "'"
    return "bash " + quoted + " " + action
}

function launchCommand(scriptUrl, action) {
    const command = bashCommand(scriptUrl, action)
    return action === "add" || action === "remove"
        ? "konsole --hold -e " + command
        : "timeout -k 1s 4s " + command
}
