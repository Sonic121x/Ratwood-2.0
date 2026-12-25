// Shared by TGUI and the classic browser asset. Keep this file usable as a plain script.
function createPinyinSearch(groups, phrases) {
  var readings = Object.create(null);
  var words = Object.create(null);
  var cache = Object.create(null);
  var keys = [];
  var oldest = 0;
  var lastInput;
  var lastQuery;

  function characters(text) {
    return text.match(/[\uD800-\uDBFF][\uDC00-\uDFFF]|[\s\S]/g) || [];
  }

  function choices(syllables) {
    var options = syllables.slice();
    syllables.forEach(function (sound) {
      if (options.indexOf(sound[0]) < 0) options.push(sound[0]);
    });
    return options;
  }

  // Most windows never search. Only expand the dictionary on first use.
  function loadReadings() {
    if (!groups) return;
    Object.keys(groups).forEach(function (group) {
      var options = choices(group.split(' '));
      characters(groups[group]).forEach(function (ch) {
        readings[ch] = options;
      });
    });
    Object.keys(phrases).forEach(function (word) {
      var first = characters(word)[0];
      var sounds = phrases[word].split(' ').map(function (sound) {
        return choices([sound]);
      });
      if (!words[first]) words[first] = [];
      words[first].push({ word: word, sounds: sounds });
      words[first].sort(function (a, b) { return b.sounds.length - a.sounds.length; });
    });
    groups = null;
    phrases = null;
  }

  function indexName(label) {
    if (cache[label]) return cache[label];
    var chars = characters(label.toLowerCase());
    var tokens = [];
    var initials = '';
    var hasReading = false;
    for (var i = 0; i < chars.length;) {
      var candidates = words[chars[i]] || [];
      var sequence = [readings[chars[i]] || []];
      for (var j = 0; j < candidates.length; j++) {
        var entry = candidates[j];
        if (chars.slice(i, i + entry.sounds.length).join('') === entry.word) {
          sequence = entry.sounds;
          break;
        }
      }
      for (var k = 0; k < sequence.length; k++) {
        var literal = chars[i++];
        if (literal === ' ') continue;
        var options = sequence[k];
        tokens.push({ literal: literal, options: options });
        initials += literal;
        if (options.length) hasReading = true;
        for (var n = 0; n < options.length; n++) initials += options[n][0];
      }
    }
    if (keys.length < 16384) {
      keys.push(label);
    } else {
      delete cache[keys[oldest]];
      keys[oldest] = label;
      oldest = (oldest + 1) % keys.length;
    }
    return (cache[label] = { tokens: tokens, initials: hasReading ? initials : '' });
  }

  // Each position is a reachable offset in the query. Merge alternatives after
  // each character so polyphonic names never generate a product of spellings.
  function matchesPinyin(label, input, prefixOnly) {
    if (typeof label !== 'string' || typeof input !== 'string' || !input) return false;
    if (lastInput !== input) {
      lastInput = input;
      lastQuery = /[a-zü]/i.test(input)
        ? input.toLowerCase().replace(/ü/g, 'v').replace(/ /g, '')
        : '';
    }
    if (!lastQuery || !/[^\x00-\x7F]/.test(label)) return false;
    loadReadings();
    var query = lastQuery;
    var index = indexName(label);
    if (index.initials.indexOf(query[0]) < 0) return false;
    if (!prefixOnly && query.length === 1) return true;
    var active = [];
    for (var i = 0; i < index.tokens.length; i++) {
      var token = index.tokens[i];
      if (!prefixOnly || !i) active.push(0);
      var next = [];
      for (var j = 0; j < active.length; j++) {
        var pos = active[j];
        for (var k = -1; k < token.options.length; k++) {
          var part = k < 0 ? token.literal : token.options[k];
          if (part[0] !== query[pos]) continue;
          var end = pos + part.length;
          if (end >= query.length) {
            if (part.indexOf(query.slice(pos)) === 0) return true;
          } else if (query.slice(pos, end) === part && next.indexOf(end) < 0) {
            next.push(end);
          }
        }
      }
      active = next;
      if (prefixOnly && !active.length) return false;
    }
    return false;
  }

  // Build large static catalogues in short batches. A search can still populate
  // any missing entry immediately, and a closed or switched view cancels work.
  matchesPinyin.prepare = function (labels) {
    var cursor = 0;
    var timer = setTimeout(batch, 0);
    function batch() {
      loadReadings();
      var end = Math.min(cursor + 128, labels.length);
      while (cursor < end) {
        var label = labels[cursor++];
        if (typeof label === 'string' && /[^\x00-\x7F]/.test(label)) indexName(label);
      }
      if (cursor < labels.length) timer = setTimeout(batch, 8);
    }
    return function () { clearTimeout(timer); };
  };
  return matchesPinyin;
}
