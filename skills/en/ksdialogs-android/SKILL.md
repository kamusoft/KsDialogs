---
name: ksdialogs-android
description: Build KsDialogs Dialog, Loading, and Toast on Android from Views or Jetpack Compose, with typed results, layout, and transitions.
license: MIT
metadata:
  language: en
  source: https://github.com/kamusoft/KsDialogs
---

# KsDialogs for Android

KsDialogs is a UI library that lets an application call a Dialog from anywhere. You write the content yourself as a View, either registered ahead of time or passed at the call site, and the caller only asks for presentation and awaits the result. Three kinds can be presented — a Dialog that receives the user's answer, a Loading that blocks interaction while work runs, and a Toast that shows a non-interactive notification. This Skill covers the Android edition, which is normally called from the default entries (`Dialog.instance`, `Loading.instance`, `Toast.instance`). In tests or an application's dependency injection, inject the `KsDialog`, `KsLoading`, or `KsToast` contract backed by `Dialog()`, `Loading()`, or `Toast()`.

Calling through a default entry and calling through an injected contract reach the same process-wide state. There is a single view registry per kind: `Dialog.instance.registry` is `DialogViewRegistry.shared`, `Loading.instance.registry` is `LoadingViewRegistry.shared`, and `Toast.instance.registry` is `ToastViewRegistry.shared`. The styles and container options set on the default entries are shared the same way. Content can be written as an Android View or in Jetpack Compose, but the registry is not split per UI technology: `register` and `registerCompose` both put entries into the same registry. In every registry an entry for one view-model type has two slots, a View factory and a view-model factory, and all three kinds offer a `show` that takes only the view-model type.

## Capability map

| Goal | API | Recipe |
|---|---|---|
| Register and show a Dialog | `DialogViewModel`, `register`, `registerCompose`, `Dialog.instance.show` | [Dialog](references/dialogs.md) |
| Let a show called before a screen exists wait, or abandon it | Coroutine cancellation | [Dialog](references/dialogs.md) |
| Recover from a configuration mistake such as a missing registration | `DialogException` | [Dialog](references/dialogs.md) |
| Let a view model report a result | `notifier` | [View models](references/view-models.md) |
| Have a view model created from its type alone | `registerViewModel`, type-based `show` / `start` | [View models](references/view-models.md) |
| Control size, placement, overlay, and outside taps | `DialogOptions`, `DialogPlacement`, View properties, `KsDialogAttributes` | [Layout](references/layout.md) |
| Place against the area inside the bars (the current page) | `DialogLayoutArea.CURRENT_PAGE`, `Modifier.markAsDialogCurrentPage()`, `DialogCurrentPage.provider` | [Layout](references/layout.md) |
| Use the system bar insets in the content | `WindowInsets.systemBars`, `setOnApplyWindowInsetsListener` | [Layout](references/layout.md) |
| Keep an input field above the soft keyboard | `Modifier.imePadding()`, `WindowInsetsCompat.Type.ime()` | [Layout](references/layout.md) |
| Animate presentation and dismissal | `DialogTransition`, `ksDialogTransition`, `KsDialogAttributes` | [Transitions](references/transitions.md) |
| Block interaction while work runs | `Loading.instance`, `LoadingStyle`, `LoadingProgressReceiver` | [Loading](references/loading.md) |
| Start Loading work off the UI thread | `actionThread`, `LoadingActionThread.MAIN` / `LoadingActionThread.BACKGROUND` | [Loading](references/loading.md) |
| Show fire-and-forget notifications | `Toast.instance`, `ToastStyle`, `ToastViewRegistry` | [Toast](references/toast.md) |

## Setup

The artifacts are published to Maven Central under the group `jp.kamusoft`. They are built with Kotlin 2.4.20 and expect a consumer-side Kotlin Gradle Plugin on the same minor line (2.4.x); the minimum supported OS is Android 7.0 (API 24). `jp.kamusoft:ksdialogs-core` carries the Android View API and does not depend on Compose, while `jp.kamusoft:ksdialogs` carries the Jetpack Compose API and depends on the core artifact at the same version, so the core arrives transitively. A release version looks like `X.Y.Z` and a prerelease like `X.Y.Z-{alpha|beta|rc}.N`.

`{version}` in the examples below is a placeholder: replace it with the version you want to use, or resolution fails. To find the current version, open the [latest release](https://github.com/kamusoft/KsDialogs/releases/latest) page, which always resolves to the most recent release.

For a View-only Android application, declare only the core artifact:

```kotlin
dependencies {
    implementation("jp.kamusoft:ksdialogs-core:{version}")
}
```

For a Compose application, declare only the Compose artifact; it brings in the core artifact transitively. The recipes use the Compose BOM 2025.05.00, which matches the library's Compose 1.8.1 line, plus Lifecycle 2.8.7 and Coroutines 1.11.0:

```kotlin
dependencies {
    implementation("jp.kamusoft:ksdialogs:{version}")
    val composeBom = platform("androidx.compose:compose-bom:2025.05.00")
    implementation(composeBom)
    implementation("androidx.compose.foundation:foundation")
    implementation("androidx.compose.material3:material3")
    implementation("androidx.lifecycle:lifecycle-runtime-compose:2.8.7")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.11.0")
}
```

For a module containing Compose content, enable Compose and apply the Compose compiler plugin with the same version as Kotlin. With Kotlin 2.4.20, the relevant build configuration is:

```kotlin
plugins {
    id("org.jetbrains.kotlin.plugin.compose") version "2.4.20"
}

android {
    buildFeatures {
        compose = true
    }
}
```

The library tracks the host `Activity` (one that is resumed and has been drawn) automatically, so application initialization is not required. A Dialog, Loading, or Toast called while there is no host yet (before the first screen is drawn at startup, or while the app is in the background) does not fail; it waits for a host to appear (for how long a Toast can wait, see "When the duration starts counting" in [Toast](references/toast.md)). Import APIs from `jp.kamusoft.ksdialogs`; Compose extensions are in `jp.kamusoft.ksdialogs.compose`.

## Minimal example

```kotlin
import jp.kamusoft.ksdialogs.Toast

fun notifySaved() {
    Toast.instance.show("Saved")
}
```

## Choose a recipe

| Goal | Recipe to read |
|---|---|
| Registration, typed results, inline content, stacked dialogs, waiting for a host and abandoning the wait, `DialogException` | [Dialog](references/dialogs.md) |
| `notifier`, view-model factories, pre-presentation configuration, the type-based `show` shared by all three kinds | [View models](references/view-models.md) |
| Placement, margins, proportional sizing, overlays, outside-tap cancellation, placement against the current page, system bar insets in the content, avoiding the soft keyboard | [Layout](references/layout.md) |
| Presets, custom asynchronous hooks, post-dismissal result delivery | [Transitions](references/transitions.md) |
| Imperative and scoped Loading, the thread work starts on, progress, styling, custom content, type-based `show` / `start` | [Loading](references/loading.md) |
| Message, registered, inline, and type-based Toast routes, when the duration starts counting | [Toast](references/toast.md) |
