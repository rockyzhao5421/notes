# 完整总结：Java 编译、打包与运行的底层链路

整体结构分三章：**编译**（增量编译 → `--source/--target` 与 `ct.sym` → 第三方库编译 → 正式编译 → Android 编译）、**打包**（普通 JAR / fat JAR / Android APK）、**运行**（标准库 → 第三方库 → Android）。Android 部分只讲和前面不同的地方。

---

# 第一章：编译

## 1.1 增量编译：用 Hello.java 走一遍

先只看普通 Java 桌面程序，只引用标准库，不涉及 `ct.sym`。

```java
// Hello.java
import java.util.ArrayList;

public class Hello {
    public static void main(String[] args) {
        ArrayList<String> list = new ArrayList<>();
        list.add("hi");
        System.out.println(list);
    }
}
```

你在 IDE 里敲下这段代码、保存。IDE 在后台做**增量编译**（概念上 = 跑 `javac`），过程中发生这几件事：

**第一步：解析名字。** IDE 看到短名 `ArrayList`，靠 `import java.util.ArrayList;` 把它映射到全限定名 `java.util.ArrayList`。这一步就是“给编译器指路”。不写 import，编译器就报 `cannot find symbol`。`java.lang.*` 是唯一隐式导入的包，所以 `String`、`System` 不用 import。

**第二步：查说明书。** `javac` 去当前 JDK 的 `lib/modules`（一个 jimage 文件，替代旧 `rt.jar`）里翻 `java.util.ArrayList` 的签名，确认：这个类存在、有无参构造方法、有 `add(Object)` 方法。查完，代码检查通过。

**第三步：生成字节码 + 写便条。** `javac` 为 `Hello` 自己生成完整的 `Hello.class`；对 `ArrayList` **不复制任何实现代码**，只在常量池里写一张“符号引用便条”：

```
#5 = Class       #6   // java/util/ArrayList
#7 = Methodref   #5.#8 // java/util/ArrayList.add:(Ljava/lang/Object;)Z
```

翻译成大白话：“请去 `java.util` 找一个叫 `ArrayList` 的类，调用它的 `add` 方法，参数 Object，返回 boolean。”`ArrayList` 的真实代码始终留在 `lib/modules` 里。

**关键区分**：`javac` 对 `Hello` 是“真的生成完整字节码”，对 `ArrayList` 只是“检查 + 写便条”。`javap -v Hello.class` 能看到那些便条，看不到 `add` 的实现。

## 1.2 为了跨版本兼容，引出 `--source`/`--target`

假设你现在装的是 JDK 17，但想让编译出的 `.class` 能跑在 JDK 8 上。直觉上你会用 `--source` 和 `--target`：

```bash
javac --source 1.8 --target 1.8 Hello.java
```

两个参数各管一件事：

| 参数 | 管什么 | 设为 1.8 的效果 |
|---|---|---|
| `--source 1.8` | **语法版本** | 拒绝 JDK 9+ 的新语法（`var`、文本块、`switch` 表达式） |
| `--target 1.8` | **字节码版本** | 生成 major version 52 的 `.class`，JDK 8 能读 |

看起来一切就绪：语法是 JDK 8 的，字节码是 JDK 8 能读的，“兼容 JDK 8”达成。

### 缺陷：它不约束 API

但这不可靠。用 JDK 17 的 `javac` 跑 `--source 1.8 --target 1.8` 编译下面这段代码：

```java
import java.util.List;

public class Hello {
    public static void main(String[] args) {
        System.out.println(List.of("hi"));   // List.of() 是 JDK 9 才有的 API
    }
}
```

**编译能过。** 但把 `.class` 放到真正的 JDK 8 上运行：

```
Exception in thread "main" java.lang.NoSuchMethodError: java.util.List.of
```

原因：`javac` 有三个相互独立的“版本维度”，`--source/--target` 只控制前两个：

| 维度 | 由谁控制 | 含义 |
|---|---|---|
| 语法版本 | `--source N` | 接受哪些语言特性 |
| 字节码版本 | `--target N` | 生成的 `.class` major version |
| **API 查找依据** | **默认是当前 JDK 的 `lib/modules`** | 检查“某个类/方法存不存在”时翻哪本字典 |

**`--source`/`--target` 不改变第三个维度。** 用 JDK 17 的 `javac` 编译，API 检查仍然翻 JDK 17 的 `lib/modules`——它“看到”了 `List.of()`，就认为合法，便条照写。至于 JDK 8 的 `List` 有没有 `of()` 方法，它根本不去查。这个“骗局”要到运行时才暴露。

## 1.3 `lib/ct.sym`：修复上述缺陷

`--source/--target` 的上述缺陷，就是 `lib/ct.sym` 存在的理由。

`lib/ct.sym` 是一本**按版本分目录的历史 API 签名合订本**：内部按 `7`、`8`、`11`、`17`… 分目录，每个目录里存放对应版本标准库的签名文件。这些文件很像 `.class`，但方法体被掏空，只保留类、方法、字段的签名——只用来“查字典”验证 API 是否存在，不含可执行逻辑。

用 `--release N` 时，`javac` 行为改变：

- **切换字典**：不再用当前 JDK 的 `lib/modules`，而是去 `lib/ct.sym` 里翻 `N` 号目录的 API 签名；
- **严格校验**：调用了 N 版本不存在的 API，在**编译期**就报 `cannot find symbol`；
- **顺带设定版本**：`--release N` 自动把 `--source` 和 `--target` 都设为 N。

回到上面的例子，改用：

```bash
javac --release 8 Hello.java
```

`javac` 翻 `ct.sym` 里 8 号目录的签名，发现 `List` 没有 `of()` 方法，**编译期直接报错**：

```
error: cannot find symbol
  symbol:   method of(java.lang.String)
  location: interface java.util.List
```

问题在编译期就被拦住，不会再拖到运行期炸 `NoSuchMethodError`。

所以 `--release N` ≈ `--source N --target N` **再加上**“把 API 查找路径指向 `ct.sym` 里 N 号目录的签名库”。

## 1.4 引用第三方库的编译

现在 `Hello.java` 不只引用 `ArrayList`，还引用了 Gson：

```java
import java.util.ArrayList;
import com.google.gson.Gson;

public class Hello {
    public static void main(String[] args) {
        ArrayList<String> list = new ArrayList<>();
        Gson gson = new Gson();
        System.out.println(gson.toJson(list));
    }
}
```

编译：

```bash
javac -cp gson.jar Hello.java
```

### `-cp` 是什么

`-cp` 是 `-classpath` 的缩写，中文叫**类路径**，它是一个**用冒号分隔的路径列表**（Windows 上用分号），告诉 `javac`（以及后面运行时的 `java`）：

> “除了 JDK 自带的字典（`lib/modules` / `ct.sym`），遇到不认识的类名时，再去这些路径里翻翻看。”

在编译阶段，它的作用是**给 `javac` 指路**：`Gson` 不是标准库，`lib/modules` 里没有它，`javac` 不知道 `Gson` 有没有 `toJson` 方法。加上 `-cp gson.jar`，`javac` 就会去 `gson.jar` 里翻 `Gson` 的签名，查到了，检查通过。

如果没有 `-cp gson.jar`：

```
error: package com.google.gson does not exist
```

因为 `javac` 在标准库字典里找不到 `Gson`，也没人告诉它去 `gson.jar` 里翻。

### 和标准库的唯一区别

`javac` 对 `Gson` 做的事和对 `ArrayList` 一样：**查签名、写便条、不复制实现**。`Hello.class` 里对 `Gson` 也只有常量池便条。

区别只在“字典”从哪来：

- **标准库**的字典由 JDK 自带（`lib/modules` / `ct.sym`），不用你指路；
- **第三方库**的字典要你自己用 `-cp` 指过去。

编译机制完全相同。编译阶段到此为止——`Gson` 的实现有没有进产物，是下一章“打包”的事。

## 1.5 正式编译：和增量编译的不同点

IDE 增量编译和正式打包（`mvn package`、`./gradlew assemble`）里的编译阶段是两套流程：

| 维度 | IDE 增量编译 | 正式打包的编译阶段 |
|---|---|---|
| 触发时机 | 敲代码/保存时，后台持续 | `mvn package` / `./gradlew assemble` 时 |
| 编译范围 | 只编译改动的文件 | 所有源码重新编译 |
| 严格性 | 较宽松，优先速度 | 严格遵循项目配置的编译参数 |
| 是否用 `ct.sym` | **不一定**。IDEA 默认不用；Eclipse 取决于是否勾选 `--release`；VS Code 构建准备阶段会初始化它 | **取决于构建配置里是否显式写了 `release`** |

**关键事实：`--release` 不是构建工具的默认动作。**

- **Maven**：`maven-compiler-plugin` 的 `<release>` **没有默认值**。只写 `<source>/<target>` 不会触发 `ct.sym`。
- **Gradle**：`options.release` 是**可选属性**，默认不设置。只用 `sourceCompatibility/targetCompatibility` 走传统路径，**不会**触发 `ct.sym`。Gradle 官方警告这种方式“保证更弱”。
- **Android（AGP）**：`compileOptions` 通常只写 `sourceCompatibility/targetCompatibility`，没有默认开启的 `release`。

**结论**：如果构建配置里**显式写了** `options.release = 17` 或 `<release>17</release>`，而代码调用了 JDK 21 才有的 API：

- IDE 增量编译可能因为没走 `ct.sym` 而不报红；
- 打包时 `javac --release 17` 直接失败，报 `cannot find symbol`。

“IDE 没报错”只代表在 IDE 的增量规则下通过了，不能替代正式打包的严格性。两者差距正好是 `ct.sym` 所代表的“API 版本边界”是否被真正激活。

**实操检查**：RN 项目的 `android/build.gradle` 里看有没有 `compileOptions { release = ... }`；Maven 的 `pom.xml` 里看有没有 `<release>`。没有就说明打包也没启用严格检查。

## 1.6 Android 编译：和普通 Java 的不同点

同样的 `Hello.java`，放到 Android 项目里编译，**编译器程序仍然是 JDK 的 `javac`**，但有几处不同：

**不同点 1：API 字典被重定向到 `android.jar`。**

普通 Java 的 `javac` 查 `lib/modules`（或 `--release` 时查 `ct.sym`）。Android 的 AGP 通过 `-bootclasspath` 把 `javac` 的 API 查找路径**强制指向** `${ANDROID_HOME}/platforms/android-XX/android.jar`。

`android.jar` 是 **stub jar**：每个方法只有签名，方法体是空的（`throw new RuntimeException("Stub!")`）。它只让编译器查说明书，不含实现。`compileSdkVersion` 决定用哪个 `android.jar`。

**不同点 2：`ct.sym` 基本不参与。**

`ct.sym` 是 JDK 为自身 `--release` 设计的“Java SE 历史 API 签名库”。Android 的 API 边界由 `android.jar` 通过 `-bootclasspath` 直接划定，完全绕过 `ct.sym`。两条路径并行，服务不同目标：`ct.sym` 管 Java SE 版本边界，`android.jar` 管 Android API 边界。

**不同点 3：编译产物不是最终产物。**

普通 Java 的 `.class` 就是最终产物（打进 JAR）。Android 的 `.class` 只是中间产物，后续要由 D8/R8 转成 `classes.dex` 才能进 APK。转换和打包在下一章展开。

**相同点**：对 `ArrayList`、`Gson` 这些被引用的类，`javac` 仍然**只查签名、写便条、不复制实现**。机制和普通 Java 完全一样，只是“字典”换了。

---

# 第二章：打包

编译只写便条，不复制第三方库的实现。但打包阶段第三方库的**实现**进不进你的产物，普通 Java 和 Android 方向正好相反。

## 2.1 普通 Java：普通 JAR 不进依赖

Maven 默认 `mvn package`、Gradle 原生 `jar` 任务，产出的 JAR **只包含项目自身的 class 和资源**，不内置任何第三方依赖。Gradle 官方文档原话是 “does not include any dependencies in the JAR”。

`Hello.class` 里对 `Gson` 的便条还在，但 `Gson` 的 class 不在 `hello.jar` 里。运行时必须靠 classpath 把依赖挂上（见第三章 3.2）。漏了 `gson.jar` → `NoClassDefFoundError`。

## 2.2 普通 Java：fat JAR 进依赖

Maven Shade、Gradle Shadow 这类插件把第三方依赖的 class **解压合并**进最终 JAR，得到一个“自包含”文件：

```bash
java -jar hello-fat.jar
```

不需要额外 classpath。代价是体积变大（哪怕只用 Gson 一两个类，整个 Gson 的 class 都会被塞进去），也可能出现“同一个类两个版本导致 `NoSuchMethodError`”的坑。Maven 用 `maven-shade-plugin`，Gradle 用 `shadowJar`。

| 打包方式 | 第三方依赖进产物吗 | 运行时怎么找依赖 |
|---|---|---|
| Maven 默认 `mvn package` | **不进** | `java -cp hello.jar:gson.jar` |
| Gradle 原生 `jar` | **不进** | 同上 |
| Maven Shade（`shade`） | **进** | `java -jar hello-fat.jar` |
| Gradle Shadow（`shadowJar`） | **进** | 同上 |

**一句话**：普通 Java **默认瘦 JAR + classpath**，要自包含得额外打 fat JAR。

## 2.3 Android：默认就把第三方依赖打进 APK

Android 的打包模型和普通 Java **方向相反**：**你通过 Gradle 声明的常规依赖，默认就会被 D8/R8 转成 DEX 塞进 APK。** 不需要额外装 Shade 插件。

在 `app/build.gradle` 里写：

```groovy
dependencies {
    implementation 'com.google.code.gson:gson:2.11.0'
    implementation 'com.facebook.react:react-native:0.xx.x'
}
```

`implementation` 和 `api` 声明的依赖，**默认就会进 APK**。两者的区别只在于“是否把依赖暴露给上层模块”，不在于“打不打包”——两者都会进产物。这些第三方 class 经 D8/R8 转成 DEX，进入 APK 的 `classes.dex`。这就是 RN 项目 APK 体积很大一部分来自第三方依赖 DEX 的原因。

要“不进 APK”，得显式用 `compileOnly`：

| 配置 | 进 APK 吗 | 典型用途 |
|---|---|---|
| `implementation` / `api` | **进** | 常规第三方库（Gson、OkHttp、RN） |
| `compileOnly` | **不进** | 编译时需要、运行时由平台提供的 API（如 `android.jar` 里的类） |

你平时写 `import android.app.Activity` 能编译，就是因为 `android.jar` 以类似 `compileOnly` 的方式参与编译，**不会**被打进 APK。

## 2.4 两边并排对比

| | 普通 Java（Maven / Gradle） | Android（AGP / Gradle） |
|---|---|---|
| **默认行为** | 普通 JAR **不含**第三方依赖 | 常规依赖（`implementation`/`api`）**自动进 APK** |
| **要“进”怎么做** | 显式配 Shade / Shadow 打 fat JAR | 默认就是进，不需要额外插件 |
| **要“不进”怎么做** | 默认就是不进 | 显式用 `compileOnly` 声明 |
| **转换环节** | 无（`.class` 直接进 JAR） | D8/R8 把 `.class` 转成 DEX |
| **体积代价** | fat JAR 明显变大 | 第三方依赖 DEX 显著占 APK 体积 |

**一句话**：桌面 Java 默认“瘦 JAR + classpath”，要自包含得额外打 fat JAR；Android 默认“胖 APK”，第三方依赖自动进 DEX，要排除得显式 `compileOnly`。

---

# 第三章：运行

## 3.1 普通 Java 引用标准库：Bootstrap ClassLoader 从 `lib/modules` 加载

编译完，`Hello.class` 里只有 `Hello` 自己的字节码和对 `ArrayList` 的便条。运行：

```bash
java Hello
```

JVM 启动，**Bootstrap ClassLoader**（启动类加载器，C++ 实现）从 JDK 的 `lib/modules` 里加载 `java.util.ArrayList` 的真实字节码。在“解析”阶段，`Hello.class` 常量池里的符号引用便条被替换成直接引用（真正的方法地址/偏移）。

**关键点**：

- 标准库**不在**你的产物里，由平台自带——桌面 JVM 带的是 `lib/modules`。
- 平台库的查找**优先级高于 classpath**。JVM 先在 `lib/modules` 找 `ArrayList`，找不到才去 `-cp` 里找你的类。
- “标准库不打包”不是“丢失”，是“交给平台自带的那份”。

## 3.2 普通 Java 引用第三方库：classpath 找，或从 fat JAR 内部找

`Hello.class` 里对 `Gson` 只有便条，`Gson` 的实现不在 `lib/modules` 里（不是标准库）。运行时怎么找，取决于第二章里用的打包方式：

**普通 JAR**：`Gson` 不在 `hello.jar` 里，靠 classpath 找：

```bash
java -cp hello.jar:gson.jar Hello
```

这里的 `-cp` 和编译阶段的 `-cp` 是同一个概念（类路径，冒号分隔的路径列表），只不过作用对象从 `javac` 换成了 `java`：**编译时告诉 `javac` 去哪查说明书，运行时告诉 JVM 去哪找实际字节码。**

JVM 按 classpath 顺序找：先在 `hello.jar` 里找 `Gson`（没有），再去 `gson.jar` 里找（有），加载执行。漏了 `gson.jar`：

```
Exception in thread "main" java.lang.NoClassDefFoundError: com/google/gson/Gson
```

这就是**编译期便条在、运行期书不在**的典型错误。

**fat JAR**：`Gson` 已经被合并进 `hello-fat.jar`，直接：

```bash
java -jar hello-fat.jar
```

不需要额外 classpath。

**和标准库的对比**：

| | 标准库（`ArrayList`） | 第三方库（`Gson`） |
|---|---|---|
| 便条在编译期写入 | 是 | 是 |
| 实现从哪加载 | 平台自带（`lib/modules`） | classpath 上的 JAR（普通 JAR）或产物内部（fat JAR） |
| 进你的产物吗 | 不进 | 普通 JAR 不进；fat jar 进 |
| 漏了会怎样 | 不会漏（平台自带） | `NoClassDefFoundError` |

## 3.3 Android 运行：和普通 Java 的不同点

同样的 `Hello.class`（已由 D8 转成 `classes.dex` 打进 APK），在 Android 上运行，有三处不同：

**不同点 1：标准库从 bootclasspath 加载，不是 `lib/modules`。**

普通 JVM 的 Bootstrap ClassLoader 读 `lib/modules`（jimage）。Android 的 **BootClassLoader** 读系统分区的 **bootclasspath**，由多个 DEX 格式 JAR 组成：

```
/apex/com.android.art/javalib/core-oj.jar      ← ArrayList、String、Object
/apex/com.android.art/javalib/core-libart.jar
/system/framework/framework.jar                 ← android.* 框架类
/system/framework/framework-graphics.jar
...
```

ART 还会用 `dex2oat` 预编译这些 DEX 成 **`boot.art` 启动镜像**，启动时直接加载镜像，省去解释 DEX 的开销。

**不同点 2：两阶段的“书”可能不是同一版。**

普通 Java 编译和运行用同一个 `lib/modules`，版本天然一致。Android 不是：

- 编译期的 `android.jar` 由项目 `compileSdkVersion` 决定（比如 34）；
- 运行期的 bootclasspath 由**设备系统版本**决定（比如 Android 10 对应 API 29）。

用了高版本才有的 API，编译能过，运行时可能 `NoSuchMethodError` / `NoClassDefFoundError`——编译期说明书上有，运行期书里没有。这是“编译期只查说明书、运行期才找实现”在 Android 上的直接后果。

**不同点 3：第三方依赖已经在 APK 里，直接从 `classes.dex` 加载。**

普通 Java 的第三方库靠 classpath 从外部 JAR 找。Android 的第三方库（`implementation`/`api` 声明的）**已经由 D8/R8 转成 DEX 打进了 APK 的 `classes.dex`**。运行时 BootClassLoader 先找 bootclasspath（标准库），找不到才去 APK 的 DEX 里找第三方库。`compileOnly` 声明的依赖不在 APK 里，运行时必须由平台或外部提供，否则 `NoClassDefFoundError`。

**和普通 Java 的运行对比汇总**：

| | 普通 Java | Android |
|---|---|---|
| 标准库加载器 | Bootstrap ClassLoader | BootClassLoader |
| 标准库位置 | `lib/modules`（jimage） | bootclasspath 的 DEX JAR + `boot.art` |
| 第三方库位置 | classpath（`-cp`）或 fat JAR 内部 | APK 的 `classes.dex`（D8/R8 转换） |
| 第三方库默认进产物吗 | 普通 JAR 不进；fat jar 进 | `implementation`/`api` **进**；`compileOnly` 不进 |
| 两阶段是否同一份 | 是 | 否（compileSdk vs 设备版本） |
| 标准库进产物吗 | 不进 | 不进 |
| 加载优先级 | 平台库 > classpath | bootclasspath > APK |

---

## 需要你确认的地方

1. **三章结构**——编译 / 打包 / 运行并列，编译章节只讲“查字典、写便条、生成字节码”，打包章节专讲“第三方库实现进不进产物”，运行章节讲“从哪加载实现”。这个拆分是否符合你要的“一章讲透一件事”？
2. **1.4 节对 `-cp` 的解释**——`-cp` = classpath，冒号分隔的路径列表，编译时告诉 `javac` 去哪查第三方类的说明书；运行时同样的 `-cp` 告诉 JVM 去哪找实际字节码。这个解释够不够简单？
3. **“IDE 保存就默默调 javac”**——准确说是“IDE 后台增量编译，概念上等于跑 javac”，不一定真启动 `javac` 进程。这个简化能接受吗？
4. **“javac 只是检查”**——对被引用类（`ArrayList`）是“检查 + 写便条”；对你自己写的类（`Hello`）是“真的生成完整字节码”。这个区分清楚了吗？
5. **Android 编译期用 `android.jar`、`ct.sym` 基本不参与**——这个理解确认吗？
6. **“IDE 不报红、打包失败”的根因**——IDE 增量编译和正式打包是两套流程，`--release` 不是默认开启的。确认吗？
7. **第三方库打包方向相反**——桌面 Java 默认瘦 JAR、要 fat 得额外配；Android 默认胖 APK、要排除得显式 `compileOnly`。这个对比确认吗？
8. **下一步动手顺序**（建议）：
   - vim + `javac` + `javap -v` 看便条；
   - `jimage list /usr/lib/jvm/default/lib/modules | grep ArrayList` 看合订本条目；
   - 造“普通 JAR + 外部依赖”小例子，体验 `-cp` 和 `NoClassDefFoundError`；
   - 再回到 Android 的 `android.jar` 和 DEX，对照差异。
