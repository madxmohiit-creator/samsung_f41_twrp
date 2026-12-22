/**
 * @license
 * SPDX-License-Identifier: Apache-2.0
 */

const REPO_FILES = [
  '.github/workflows/build.yml',
  'twrp/device/samsung/f41/Android.mk',
  'twrp/device/samsung/f41/AndroidProducts.mk',
  'twrp/device/samsung/f41/BoardConfig.mk',
  'twrp/device/samsung/f41/device.mk',
  'twrp/device/samsung/f41/twrp_f41.mk',
  'twrp/device/samsung/f41/configs/kernel/f41.cfg',
  'twrp/device/samsung/f41/configs/kernel/exynos9611.cfg',
  'twrp/device/samsung/f41/recovery/root/init.recovery.exynos9611.rc',
  'twrp/device/samsung/f41/recovery/root/system/etc/recovery.fstab',
  'twrp/device/samsung/f41/recovery/root/system/etc/twrp.flags',
  'README.md',
];

export default function App() {
  return (
    <main className="min-h-screen bg-zinc-950 text-zinc-100 px-6 py-12 font-sans">
      <div className="mx-auto max-w-2xl space-y-8">
        <header className="space-y-2 border-b border-zinc-800 pb-6">
          <h1 className="text-2xl font-semibold tracking-tight">
            Galaxy F41 (SM-F415F) — TWRP 12.1
          </h1>
          <p className="text-sm text-zinc-400">
            Standalone device tree and GitHub Actions workflow prepared from
            Parbindar7&apos;s Exynos 9611 repositories.
          </p>
        </header>

        <section className="space-y-3">
          <h2 className="text-sm font-medium uppercase tracking-wider text-zinc-400">
            Build Steps
          </h2>
          <ol className="list-decimal space-y-2 pl-5 text-sm text-zinc-200">
            <li>Push this repository to a public GitHub repo using the GitHub button.</li>
            <li>Open the repository&apos;s Actions tab and enable workflows if asked.</li>
            <li>
              Run <strong>Build TWRP for Galaxy F41</strong> and choose the kernel
              branch (<code>lineage-24.0</code>, <code>lineage-23.2</code>, or{' '}
              <code>lineage-24.0-KSUN</code>).
            </li>
            <li>
              Download <code>recovery.img</code> and <code>twrp_f41.tar.md5</code>{' '}
              from the repo&apos;s <strong>Releases</strong> tab (or{' '}
              <strong>Artifacts</strong> → <code>twrp-f41-recovery</code> on the
              run&apos;s Summary page).
            </li>
          </ol>
        </section>

        <section className="space-y-3">
          <h2 className="text-sm font-medium uppercase tracking-wider text-zinc-400">
            Included Files
          </h2>
          <ul className="divide-y divide-zinc-800/80 rounded-lg border border-zinc-800 bg-zinc-900/50 text-xs font-mono text-zinc-300">
            {REPO_FILES.map((file) => (
              <li key={file} className="px-4 py-2">
                {file}
              </li>
            ))}
          </ul>
        </section>
      </div>
    </main>
  );
}
