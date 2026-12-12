import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/config/app_config.dart';
import 'package:haka_comic/views/settings/widgets/category_selection_grid.dart';

/// 所有分类
List<String> categories = [
  "排行榜",
  "留言板",
  "最近更新",
  "随机本子",
  "大家都在看",
  "大濕推薦",
  "那年今天",
  "官方都在看",
  "嗶咔漢化",
  "全彩",
  "長篇",
  "同人",
  "短篇",
  "圓神領域",
  "碧藍幻想",
  "CG雜圖",
  "英語 ENG",
  "生肉",
  "純愛",
  "百合花園",
  "後宮閃光",
  "扶他樂園",
  "耽美花園",
  "偽娘哲學",
  "單行本",
  "姐姐系",
  "妹妹系",
  "性轉換",
  "SM",
  "足の恋",
  "人妻",
  "NTR",
  "強暴",
  "非人類",
  "艦隊收藏",
  "Love Live",
  "SAO 刀劍神域",
  "Fate",
  "東方",
  "WEBTOON",
  "禁書目錄",
  "歐美",
  "Cosplay",
  "重口地帶",
];

class VisibleCategories extends StatefulWidget {
  const VisibleCategories({super.key});

  @override
  State<VisibleCategories> createState() => _VisibleCategoriesState();
}

class _VisibleCategoriesState extends State<VisibleCategories> {
  List<String> selectedCategories = List.from(
    AppConf().visibleCategories.isEmpty
        ? categories
        : AppConf().visibleCategories,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('首页分类', maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          TextButton(
            onPressed: selectedCategories.toSet().containsAll(categories)
                ? null
                : () {
                    setState(() => selectedCategories = List.of(categories));
                    AppConf().visibleCategories = [];
                  },
            child: const Text('全选'),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (selectedCategories.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Text(
                  '未选择分类，首页将显示全部分类。',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            Expanded(
              child: CategorySelectionGrid(
                categories: categories,
                selected: selectedCategories,
                onChanged: _toggleCategory,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _toggleCategory(String item, bool selected) {
    setState(() {
      if (selected) {
        selectedCategories.add(item);
      } else {
        selectedCategories.remove(item);
      }
      AppConf().visibleCategories =
          selectedCategories.toSet().containsAll(categories)
          ? []
          : List.from(selectedCategories);
    });
  }
}
