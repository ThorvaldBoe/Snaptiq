# Snaptiq

Snaptiq is a focused utility for fixing PNG alpha transparency problems in print-on-demand workflows.

Many print-on-demand pipelines treat semi-transparent PNG pixels inconsistently, which can create unwanted halos, faded edges, or unexpected garment-print artifacts. Snaptiq's first goal is to make those alpha values explicit and predictable before artwork is uploaded for production.

## Project status

Basic features are now working:

- CLI version
- Core library
- Web version

Next steps:

- Desktop application
- Copy paste workflow support
- Smart thresholding

## Web version
The web version of Snaptiq is available here:

https://artsyvista.com/snaptiq

## Repository layout

```text
Snaptiq.sln       .NET solution file.
package.json      Web build and test scripts.
src/
  Snaptiq.Core/   Class library for PNG alpha normalization.
  Snaptiq.Cli/    Console application entry point.
  Snaptiq.Tests/  xUnit test project for core behavior.
web/
  src/            TypeScript Snaptiq engine, embeddable widget, and demo page.
  test/           Vitest coverage for the TypeScript engine.
```

## Build

Install the .NET 10 SDK, then run:

```bash
dotnet build Snaptiq.sln
```

Install Node.js dependencies, then run the web checks:

```bash
npm install
npm run web:test
npm run web:build
```

## Snaptiq CLI

Download the latest CLI release from GitHub Releases:

https://github.com/ThorvaldBoe/Snaptiq/releases/latest

The CLI is distributed as platform-specific ZIP files.

After downloading, extract the ZIP and run:

```bash
snaptiq --help
```

## Snaptiq Web

The local web app remains a Vite client app:

```bash
npm run web:dev
npm run web:build
```

The embeddable widget build exposes `window.SnaptiqWeb` and writes stable assets to `web/dist-embed/`:

```bash
npm run build:embed
```

Copy `web/dist-embed/snaptiq-web.js` and `web/dist-embed/snaptiq-web.css` into the host site, such as
`ArtsyVistaWeb/public/vendor/snaptiq-web/`, then load both files on the host page.

```html
<link rel="stylesheet" href="/vendor/snaptiq-web/snaptiq-web.css" />
<div id="snaptiq-tool"></div>
<script src="/vendor/snaptiq-web/snaptiq-web.js"></script>
<script>
  window.SnaptiqWeb.mount('#snaptiq-tool', {
    initialThreshold: 128,
    sampleImageUrl: '/vendor/snaptiq-web/sampleimage.png'
  });
</script>
```

`mount(target, options?)` accepts a CSS selector string or an `HTMLElement`. Use
`window.SnaptiqWeb.unmount(target)` to destroy a mounted widget.

Widget options:

- `initialThreshold?: number` sets the starting cleanup threshold.
- `sampleImageUrl?: string` overrides the bundled sample PNG path for embedded deployments. If omitted,
  Snaptiq keeps using `/samples/sampleimage.png`, which preserves the local standalone behavior.
