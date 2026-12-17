import 'package:material_ui/material_ui.dart';
import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/views/settings/widgets/category_selection_grid.dart';

/// 哔咔所有分类
const List<String> categories = [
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

class Blacklist extends StatefulWidget {
  const Blacklist({super.key});

  @override
  State<Blacklist> createState() => _BlacklistState();
}

class _BlacklistState extends State<Blacklist> {
  List<String> selectedCategories = List.from(AppConf().blacklist);

  @override
  Widget build(BuildContext context) {
    return CategorySelectionList(
      title: '选择要屏蔽的分类',
      summary: selectedCategories.isEmpty
          ? '未屏蔽分类'
          : '已屏蔽 ${selectedCategories.length} 项',
      categories: categories,
      selected: selectedCategories.toSet(),
      onChanged: _toggleCategory,
    );
  }

  void _toggleCategory(String item, bool selected) {
    setState(() {
      if (selected) {
        selectedCategories.add(item);
      } else {
        selectedCategories.remove(item);
      }
      AppConf().blacklist = List.from(selectedCategories);
    });
  }
}
