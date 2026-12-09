import org.jetbrains.kotlin.gradle.plugin.mpp.apple.XCFramework

plugins {
    alias(libs.plugins.kotlin.multiplatform)
    alias(libs.plugins.kotlin.serialization)
}

// Lõi tính toán thuần Kotlin. Android dùng trực tiếp target JVM; app iOS (SwiftUI) dùng XCFramework "LichAmCore".
// Biên dịch thư viện iOS (klib) chạy được trên Windows nhờ kotlin.native.enableKlibsCrossCompilation (gradle.properties);
// ghép framework, XCFramework và chạy test trên trình giả lập chỉ chạy trên macOS (CI: .github/workflows/ios.yml).
kotlin {
    jvmToolchain(17)
    jvm()

    val xcf = XCFramework("LichAmCore")
    listOf(iosArm64(), iosSimulatorArm64()).forEach { target ->
        target.binaries.framework {
            baseName = "LichAmCore"
            // Tĩnh: nhúng thẳng vào app và widget, không phải ký, chép framework động riêng.
            isStatic = true
            xcf.add(this)
        }
    }

    sourceSets {
        commonMain.dependencies {
            implementation(libs.kotlinx.serialization.json)
        }
        commonTest.dependencies {
            implementation(kotlin("test"))
        }
        jvmTest.dependencies {
            implementation(libs.kotlinx.serialization.json)
        }
    }
}

// Golden test đọc file JSONL xuất từ engine Dart của app Flutter đang chạy.
tasks.withType<Test>().configureEach {
    systemProperty("golden.dir", rootProject.file("golden/out").absolutePath)
    maxHeapSize = "2g"
}
