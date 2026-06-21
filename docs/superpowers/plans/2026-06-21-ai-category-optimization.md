# AI 分类优化实现计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 优化 AI 分类系统，补充易混淆场景规则（"转账备注"→转账红包，"先购后付"→日用百货）

**Architecture:** 采用 AI prompt 优化 + 关键词扩展两者结合的方式，在现有 `AiCategoryService` 中修改 prompt 和 `fallbackCategory` 方法

**Tech Stack:** Dart, Flutter, 正则表达式

---

## 文件结构

| 文件 | 操作 | 职责 |
|------|------|------|
| `lib/features/import/data/ai_category_service.dart` | 修改 | AI prompt 和关键词回退逻辑 |

---

## Task 1: 优化 AI Prompt

**Files:**
- Modify: `lib/features/import/data/ai_category_service.dart:33-44`

- [ ] **Step 1: 修改 prompt 添加分类规则**

找到第 33-44 行的 prompt，修改为：

```dart
final prompt = '''请为以下账单分类，返回 JSON 格式：
{"categories": [{"index": 0, "category": "分类名"}, ...]}

账单列表：
${buffer.toString()}
可选支出分类：餐饮美食、交通出行、休闲娱乐、日用百货、住房物业、转账红包、其他
可选收入分类：工资薪水、奖金、投资理财、兼职副业、红包、其他

分类规则：
- 含"转账"字眼 → 转账红包
- 含"先购后付" → 日用百货

注意：
1. 根据账单标题判断是支出还是收入，选择对应分类
2. 如果无法判断，默认归为"其他"
3. 只返回 JSON，不要其他文字''';
```

- [ ] **Step 2: 验证修改**

检查文件语法正确，无编译错误。

---

## Task 2: 扩展关键词回退

**Files:**
- Modify: `lib/features/import/data/ai_category_service.dart:103-139`

- [ ] **Step 1: 修改转账红包关键词匹配**

找到第 135-137 行的转账红包匹配逻辑：

```dart
// 修改前
} else if (title.contains('转账') || title.contains('红包')) {
  return '转账红包';
}
```

修改为：

```dart
// 修改后 — 使用正则匹配所有包含"转账"的文本
} else if (RegExp(r'转账').hasMatch(title) || title.contains('红包') ||
           title.contains('提现') || title.contains('还款')) {
  return '转账红包';
}
```

- [ ] **Step 2: 添加日用百货关键词**

在日用百货分类逻辑后添加"先购后付"匹配：

找到第 129-131 行：

```dart
// 修改前
} else if (title.contains('购物') || title.contains('超市') || title.contains('商场') ||
           title.contains('淘宝') || title.contains('京东') || title.contains('日用')) {
  return '日用百货';
}
```

修改为：

```dart
// 修改后
} else if (title.contains('购物') || title.contains('超市') || title.contains('商场') ||
           title.contains('淘宝') || title.contains('京东') || title.contains('日用') ||
           title.contains('先购后付')) {
  return '日用百货';
}
```

- [ ] **Step 3: 验证修改**

检查文件语法正确，无编译错误。

---

## Task 3: 测试验证

**Files:**
- 无新增文件，手动测试

- [ ] **Step 1: 运行 Flutter 分析**

```bash
cd D:/codes/expense-tracker && flutter analyze
```

Expected: 无错误

- [ ] **Step 2: 构建 APK 验证**

```bash
cd D:/codes/expense-tracker && export FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn" && export PUB_HOSTED_URL="https://pub.flutter-io.cn" && flutter build apk --release --no-tree-shake-icons --android-skip-build-dependency-validation
```

Expected: 构建成功

---

## 验收标准

1. ✅ AI prompt 包含"转账"和"先购后付"的分类规则
2. ✅ 关键词回退能匹配任意包含"转账"的文本
3. ✅ 关键词回退能匹配"先购后付"
4. ✅ Flutter analyze 无错误
5. ✅ APK 构建成功
