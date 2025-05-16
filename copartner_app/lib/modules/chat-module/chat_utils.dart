// lib/modules/chat-module/chat_utils.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import 'package:copartner/services/language_provider.dart';

class ChatUtils {
  final _supabase = Supabase.instance.client;

  Future<List<Map<String, dynamic>>> fetchCategories() async {
    final res = await _supabase
        .from('categories')
        .select()
        .order('id', ascending: true);
    return List<Map<String, dynamic>>.from(res);
  }

  Future<List<Map<String, dynamic>>> fetchIssues(int categoryId) async {
    final res = await _supabase
        .from('issues')
        .select()
        .eq('category_id', categoryId)
        .order('id', ascending: true);
    return List<Map<String, dynamic>>.from(res);
  }

  Future<List<Map<String, dynamic>>> fetchSolutions(int issueId) async {
    final res = await _supabase
        .from('solutions')
        .select()
        .eq('issue_id', issueId)
        .order('id', ascending: true);
    return List<Map<String, dynamic>>.from(res);
  }

  Future<List<Map<String, dynamic>>> fetchAllPatterns() async {
    final res =
        await _supabase.from('patterns').select().order('id', ascending: true);
    return List<Map<String, dynamic>>.from(res);
  }

  String formatSolution(BuildContext context, List<Map<String, dynamic>> rows) {
    final isEnglish =
        Provider.of<LanguageProvider>(context, listen: false).isEnglish;
    if (rows.isEmpty) {
      return isEnglish
          ? 'No solution found. Please contact support.'
          : 'Walang nahanap na solusyon. Mangyaring kontakin ang support.';
    }
    return rows
        .map((r) => isEnglish ? r['en_solution'] : r['tl_solution'])
        .join('\n\n');
  }

  Future<String> getAnswer(BuildContext context, String text) async {
    final isEnglish =
        Provider.of<LanguageProvider>(context, listen: false).isEnglish;

    // 1) Normalize & tokenize user input
    final lower = text.toLowerCase();
    final cleanedInput =
        lower.replaceAll(RegExp(r'[^\w\s]'), ' '); // remove punctuation
    final rawTokens =
        cleanedInput.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    const stopWords = {
      // English function words
      'i', 'me', 'my', 'you', 'your', 'he', 'she', 'it', 'we', 'they',
      'am', 'is', 'are', 'was', 'were', 'be', 'been', 'being',
      'have', 'has', 'had', 'do', 'does', 'did',
      'the', 'a', 'an', 'and', 'or', 'but', 'if', 'so', 'what', 'to',
      'in', 'on', 'for', 'with', 'at', 'by', 'from',

      // Common Tagalog fillers / greetings
      'ang', 'ng', 'sa', 'mga', 'ko', 'mo', 'ni', 'niya',
      'po', 'ho', 'sir', 'maam', 'good', 'gud', 'gm', 'ga', 'pm', 'afternoon',
      'morning'
    };

    final tokens = rawTokens.where((t) => !stopWords.contains(t)).toSet();

    // 2) Load all patterns
    final patterns = await fetchAllPatterns();
    Map<String, dynamic>? matchedPattern;

    // 3) Try matching each pattern record
    for (var p in patterns) {
      final raw = (p['pattern'] as String).toLowerCase();
      final variants =
          raw.split('|').map((v) => v.trim()).where((v) => v.isNotEmpty);
      for (var variant in variants) {
        final cleanedVar = variant.replaceAll(RegExp(r'[^\w\s]'), ' ');
        final words = cleanedVar
            .split(RegExp(r'\s+'))
            .where((w) => w.isNotEmpty)
            .toList();

        if (words.length == 1) {
          if (tokens.contains(words.first)) {
            matchedPattern = p;
            break;
          }
        } else {
          // require all words for multi-word patterns
          if (words.every(tokens.contains)) {
            matchedPattern = p;
            break;
          }
        }
      }
      if (matchedPattern != null) break;
    }

    // 4) If matched, fetch & return solutions
    if (matchedPattern != null) {
      final issueId = matchedPattern['issue_id'] as int;
      final sols = await fetchSolutions(issueId);
      return formatSolution(context, sols);
    }

    // 5) Fallback (LDIMS-specific, no filler words)
    return isEnglish
        ? "Unable to identify your LDIMS issue. Please make your statement is simple and accurate regarding the issue so that I can help you better."
        : "Hindi matukoy ang iyong LDIMS isyu. Pakigawing simple at tumpak ang iyong pahayag tungkol sa isyu upang matulungan kitang mas mahusay.";
  }
}
