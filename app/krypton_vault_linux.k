// Native preview. The shared model is exercised with synthetic data only.
import "k:objk_runtime"
import "k:socam_linux/app"
import "k:socam_linux/window"
import "k:socam_linux/events"
import "k:smack/compositor"
import "k:smack/geometry"
import "k:wayland"
import "k:vault_model"
import "k:json_parse"

let closed = 0

func onClose(ctx, objectId, opcode, offset, sizeBytes) {
    closed = 1
    emit 0
}

func drawPreview(surface, itemLabel) {
    smackSurfaceClear(surface, colorRGB(26, 18, 18))
    smackSurfaceFillRect(surface, 0, 0, 184, 320, colorRGB(40, 28, 28))
    smackSurfaceFillRect(surface, 16, 76, 152, 34, colorRGB(76, 39, 55))
    smackSurfaceFillRect(surface, 208, 76, 200, 64, colorRGB(61, 30, 42))
    smackSurfaceFillRect(surface, 428, 76, 268, 208, colorRGB(40, 28, 28))

    let ink = 0xF0EDF8
    let muted = 0xB7AFCB
    let font = wlFontLoad()
    let pixels = smackSurfaceBuffer(surface)
    fbDrawText(pixels, 720, 320, font, 24, 24, "Krypton Vault", ink)
    fbDrawText(pixels, 720, 320, font, 24, 85, "All Items", ink)
    fbDrawText(pixels, 720, 320, font, 24, 124, "Logins", muted)
    fbDrawText(pixels, 720, 320, font, 24, 158, "Secure Notes", muted)
    fbDrawText(pixels, 720, 320, font, 24, 192, "Credit Cards", muted)
    fbDrawText(pixels, 720, 320, font, 24, 226, "Identities", muted)
    fbDrawText(pixels, 720, 320, font, 208, 24, "All Items", ink)
    fbDrawText(pixels, 720, 320, font, 220, 92, itemLabel, ink)
    fbDrawText(pixels, 720, 320, font, 444, 96, "Example note", ink)
    fbDrawText(pixels, 720, 320, font, 444, 131, "Synthetic content", muted)
    fbDrawText(pixels, 720, 320, font, 208, 289, "Preview only - encrypted storage and unlock are pending.", muted)
}

just run {
    let payload = vmAppend(vmEmptyPlain(), vmNoteItem("Example note", "Synthetic content"))
    // Register directly through libobjk for AArch64 seeds whose declaration
    // lowering fails before the application entry point.
    let runtime = okKRuntime(4096)
    let previewClass = okKClass(runtime, "LinuxVaultPreview", 0)
    doKRegister(runtime, previewClass)
    let preview = okKNew(runtime, previewClass)
    doKSet(runtime, preview, "itemCount", vmCount(payload))
    let count = okKGet(runtime, preview, "itemCount")
    doKRelease(runtime, preview)
    if count != 1 {
        printErr("Vault preview model check failed")
        exit(1)
    }
    if argCount() > 0 {
        if arg(0) == "--smoke" {
            print("Vault model and libobjk object storage ready")
            exit(0)
        }
    }

    let app = socamLinuxAppConnect()
    if app == 0 {
        printErr("Could not connect to Wayland")
        exit(1)
    }
    let win = socamLinuxWindowCreate(app, 720, 320, "Krypton Vault")
    if win == 0 {
        socamLinuxAppQuit(app)
        exit(1)
    }

    let surface = smackSurface(720, 320)
    drawPreview(surface, vmEntryLineAt(jpParse(vmPlainJson(payload)), "items.0"))
    if socamLinuxAppDrain(app, win) == 0 {
        socamLinuxAppQuit(app)
        exit(1)
    }
    win = socamLinuxAppRepaint(app, win, surface)
    if win == 0 {
        socamLinuxAppQuit(app)
        exit(1)
    }
    if argCount() > 0 {
        if arg(0) == "--wayland-smoke" {
            print("Vault preview presented on Wayland")
            socamLinuxAppQuit(app)
            exit(0)
        }
    }

    app = socamLinuxOnEvent(app, getField(win, "top"), 1, 0, funcptr(onClose))
    while closed == 0 {
        if socamLinuxAppPump(app) == 0 { closed = 1 }
    }
    socamLinuxAppQuit(app)
}
