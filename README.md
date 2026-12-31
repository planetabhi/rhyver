# rhyver

rhyver is a small web user interface (UI) framework that you write in Blood. It builds on the Blood `ui` package and compiles to WebAssembly.

## Requirements

- Blood 0.0.28
- LLVM and LLD
- Node.js or Bun, to serve the demo
- Xcode Command Line Tools, to run the tests on macOS

The first web build also needs a network connection.

The following command installs Blood:

```shell-session
$ curl -fsSL https://blood-lang.org/install.sh | sh
```

The workspace pins Blood 0.0.28. If you have a different version, Blood asks to download the pinned version.

The following command installs LLVM and LLD with Homebrew:

```shell-session
$ brew install llvm lld
```

## Build and test

Run the commands in this section from the repository root.

Add Blood to your `PATH`:

```shell-session
$ export PATH="$HOME/.blood/bin:$PATH"
```

Check the code:

```shell-session
$ blood check
```

Run the tests:

```shell-session
$ blood test
```

Run the linter:

```shell-session
$ blood lint
```

Build the demo app:

```shell-session
$ sh demo/build.sh
```

Start a local web server. The server runs until you stop it:

```shell-session
$ node demo/serve.mjs
```

To use Bun, replace `node` with `bun`. To use a different port, set `PORT`.

In a browser, open `http://localhost:8080`.

The build script downloads the browser host from the Blood release that matches your compiler. To use a local checkout instead, set `BLOOD_SRC`.

Do not export `BLOOD_CC` in your shell because the tests fail to link with the Homebrew version of Clang. The build script sets `BLOOD_CC` for the web build only.

## Layout

The following table describes the main paths:

| Path | Contents |
|---|---|
| `lib/` | The `rhyver` package, which has the theme, components, and tests |
| `demo/` | The `rhyver.demo` package, which is an example web app |
| `workspace.blood` | The workspace members and the pinned Blood version |

## Write an app

An app has a `State` type, a `Msg` type, a `draw` function, and an `on` function. The app owns all state. The `draw` function describes the page from the state. The `on` function changes the state when it receives a message.

For a complete app, refer to [`demo/app.blood`](demo/app.blood). The [`demo/host.blood`](demo/host.blood) file connects the app to the browser. This file is the same for every app except for its namespace.

In the following steps, replace `<app-name>` with a lowercase name without hyphens, such as `myapp`:

1. Copy the `demo/` directory to `<app-name>/`. If `<app-name>/dist/` exists, delete it.

1. In `package.blood`, `app.blood`, and `host.blood` in the `<app-name>/` directory, replace `rhyver.demo` with `<app-name>`.

1. In `workspace.blood`, add `"<app-name>"` to `members`.

1. Update the lock file:

    ```shell-session
    $ blood pkg lock
    ```

1. Build the app:

    ```shell-session
    $ sh <app-name>/build.sh
    ```

## Components

The first arguments of every component are the view, the key, and the theme. The theme is `rhyver.Theme.dark()` or `rhyver.Theme.light()`.

The following example draws a button, an input, and a switch:

```blood
let t = rhyver.Theme.dark()
rhyver.button(mut v, "save", t, "Save", .Save, .{ kind: .Primary })
rhyver.input(mut v, "name", t, "Name", s.name, s.error, |move text| Msg.Name { text }, .{})
rhyver.switch(mut v, "notify", t, "Email notifications", s.notify, .Notify, .{})
```

The following table lists the options for each component:

| Component | Options |
|---|---|
| `button` | `kind`, `disabled`, and `fill` |
| `input` | `disabled` and `read_only` |
| `switch` | `disabled` |
| `dialog` | None |

The `kind` option accepts `.Primary`, `.Secondary`, or `.Danger`. An input with an empty error string shows no error message.

### Add a dialog

Declare a dialog last inside a root `v.stack` so that it covers the page:

```blood
v.stack("app", ui.Box { h: .Fill }) { mut v =>
    v.col("page", ui.Box { h: .Fill }) { mut v =>
        rhyver.button(mut v, "open", t, "About", .Open, .{})
    }
    rhyver.dialog(mut v, "about", t, "About", s.open, .Close) { mut v =>
        v.label("Body")
    }
}
```

Your app moves focus when it opens and closes the dialog. The following example moves focus to the close button and then back to the button that opened the dialog:

```blood
.Open => {
    s.open = true
    cmds.focus(rhyver.dialog_close_id(ui.key("app"), "about"))
}
.Close => {
    s.open = false
    cmds.focus(rhyver.button_id(ui.key("app").child("page"), "open"))
}
```

The `rhyver.button_id`, `rhyver.input_id`, `rhyver.switch_id`, and `rhyver.dialog_close_id` functions take the ID of the parent and the key of the component.

