//=============================================================================
//  MuseScore 4 plugin: Caeciliae chant input  -- v0.6.4
//=============================================================================
//
//Copyright (c) 2026 Diego Denolf (graffesmusic)
// Developed with the help of Claude (Anthropic).
//
//This program is free software: you can redistribute it and/or modify
//it under the terms of the GNU General Public License as published by
//the Free Software Foundation, either version 3 of the License, or
//(at your option) any later version.
//
//This program is distributed in the hope that it will be useful,
//but WITHOUT ANY WARRANTY; without even the implied warranty of
//MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
//GNU General Public License for more details.
//
//You should have received a copy of the GNU General Public License
//along with this program. If not, see <https://www.gnu.org/licenses/>.
//
//=============================================================================
//
//  Enter Gregorian chant with the Caeciliae font.
//
//  You type ONE line of neume codes and ONE line of words. A backslash (\)
//  separates syllables in both lines (the Caeciliae font does not use it):
//
//     codes :  7d\1p\2p\45P\54C
//     words :  Ky-\ri-\e\e-\lé-
//
//  The syllable n of the code line belongs to the syllable n of the words line.
//  On insertion the plugin creates one hidden note per syllable and attaches
//     lyrics line 1 = the neume code, in the Caeciliae Staffless font
//     lyrics line 2 = the word syllable (a trailing "-" continues the word)
//  so MuseScore does the spacing and the system and page breaks.
//
//  Install: copy to <Documents>/MuseScore4/Plugins/ and enable it in
//           Home > Plugins (restart MuseScore).
//  Settings and your text are stored in caeciliae-chant-ms4.json next to this file.
//
//  Score set-up (once, then save it as a template):
//    - one staff with 4 lines, no clef, no key or time signature shown, barlines off
//    - the Caeciliae fonts must be installed
//=============================================================================

import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import MuseScore 3.0
import FileIO 3.0

MuseScore {
    id: chantRoot
    version: "0.6.4"
    title: "Caeciliae chant input"
    description: "Enter Gregorian chant with the Caeciliae font: neume codes and syllables become hidden notes with lyrics"
    categoryCode: "composing-arranging-tools"
    thumbnailName: "caeciliae-chant-ms4.png"
    requiresScore: true
    pluginType: "dialog"
    width: 1500
    height: 820

    property string previewFont: previewFontField.text.trim()
    property int previewSize: previewSizeBox.value
    property string lyricFont: lyricFontField.text.trim()
    // trailing no-break spaces after the last syllable of a word (the gap between words)
    property string gapStr: new Array(wordGapBox.value + 1).join("\u00A0")

    // the two selected heights (picked on the mini staff)
    property string h1Char: "3"
    property string h2Char: "5"
    property int pickTarget: 1

    // the syllables of both lines, and the one the cursor is in
    property var rows: buildRows(codeField.text, lyricsField.text)
    property int curSyl: codeField.text.substring(0, codeField.cursorPosition).split("\\").length - 1

    // heights from the top of the range to the bottom (1, 3, 5, 7 are the four lines)
    property var heightChars: ["Z", "9", "8", "7", "6", "5", "4", "3", "2", "1", "0", "A", "B"]

    // palette groups. c = what is typed, g = glyph shown on the button (default: height 3 + c),
    // txt = plain text shown instead of a glyph, tip = hover text
    property var palette: [
        { title: "One height (the blue marker)", kind: "single", items: [
            { c: "d", g: "7d", tip: "Do clef (7d = on the top line)" },
            { c: "f", g: "5f", tip: "Fa clef (only valid at heights 5 and 7)" },
            { c: "p", tip: "Punctum" },
            { c: "v", tip: "Virga" },
            { c: "n", tip: "Punctum inclinatum" },
            { c: "q", tip: "Quilisma" },
            { c: "w", tip: "Hollow note" },
            { c: "s", tip: "Strophicus" },
            { c: "o", tip: "Oriscus, descending" },
            { c: "O", tip: "Oriscus, ascending" },
            { c: "L", g: "4L3l", tip: "Descending liquescent, upper element (4L3l)" },
            { c: "l", g: "4L3l", tip: "Descending liquescent, lower element (4L3l)" },
            { c: "K", g: "6k7K", tip: "Ascending liquescent, upper element (6k7K)" },
            { c: "k", g: "6k7K", tip: "Ascending liquescent, lower element (6k7K)" },
            { c: "b", g: "4b", tip: "Flat (only between the lines)" },
            { c: "a", g: "4a", tip: "Natural (only between the lines)" },
            { c: "u", tip: "Custos (it ends the line: system break and repeated clef when 'Break lines at custos' is on)" },
            { c: "N", g: "5v4N3N", tip: "Liquescent inclinatum (see 5v4N3N in the reference)" }
        ] },
        { title: "Two heights (blue and orange markers)", kind: "pair", items: [
            { c: "P", order: "asc",  g: "35P", tip: "Podatus (the lower height is typed first)" },
            { c: "C", order: "desc", g: "53C", tip: "Clivis (the upper height is typed first)" },
            { c: "R", order: "desc", g: "4p53R4P", tip: "Porrectus: upper height, lower height, R (usually between other elements: 4p53R4P)" },
            { c: "x", order: "any",  g: "2p24x4p", tip: "Connecting line between two heights" },
            { c: "X", order: "any",  g: "57X7L75x5l", tip: "A longer line than x, so that it does not join the staff line (57X7L75x5l)" },
            { tpl: "{hi}L{lo}l", g: "4L3l", tip: "Descending liquescent: upper height + L, lower height + l (4L3l)" },
            { tpl: "{lo}k{hi}K", g: "6k7K", tip: "Ascending liquescent: lower height + k, upper height + K (6k7K)" }
        ] },
        { title: "Marks (the orange marker gives the height)", kind: "mark", items: [
            { c: ".", g: "3p3.", tip: "Punctum mora" },
            { c: "h", g: "3p3h", tip: "Horizontal episema below" },
            { c: "H", g: "3p3H", tip: "Horizontal episema above" },
            { c: "i", g: "3p3i", tip: "Ictus (vertical episema) below" },
            { c: "I", g: "3p3I", tip: "Ictus (vertical episema) above" }
        ] },
        { title: "Spacing, bars and signs", kind: "plain", items: [
            { c: "_",  g: "_",  tip: "Empty staff, width 1 (presumably the widest)" },
            { c: "=",  g: "=",  tip: "Empty staff, width 2" },
            { c: "-",  g: "-",  tip: "Empty staff, width 3" },
            { c: "'",  g: "'",  tip: "Empty staff, width 4 (the narrowest)" },
            { c: " ",  txt: "space", tip: "A gap WITHOUT staff lines" },
            { c: "+",  g: "+",  tip: "Quarter bar" },
            { c: ";",  g: ";",  tip: "Half bar" },
            { c: "|",  g: "|",  tip: "Full bar" },
            { c: "||", g: "||", tip: "Double bar" },
            { c: ",",  g: ",",  tip: "Comma (virgula)" },
            { c: "~",  g: "~",  tip: "Accent mark above the staff (see the reference)" },
            { c: "VV", g: "VV", tip: "Verse sign (typed VV)" },
            { c: "RR", g: "RR", tip: "Response sign (typed RR)" },
            { c: "AA", g: "AA", tip: "Antiphon sign (typed AA)" },
            { c: "\\#\\", txt: "line break", tip: "Line break: an automatic custos (height of the next neume), a system break, and the clef repeated. Type it as a syllable of its own: ...5p\\#\\3p..." },
            { c: "\\", txt: "\\ syll.", tip: "Syllable break: starts the next syllable (also type it in the words line)" }
        ] }
    ]

    // examples from the 0.9.9 reference sheet
    property var exampleList: [
        { t: "Punctum with mora (3p3.)",              c: "3p3." },
        { t: "Punctum with ictus above (3p3I)",       c: "3p3I" },
        { t: "Podatus (35P)",                         c: "35P" },
        { t: "Podatus with mora (34P2.3.)",           c: "34P2.3." },
        { t: "Clivis (53C)",                          c: "53C" },
        { t: "Clivis with ictus (53C3i)",             c: "53C3i" },
        { t: "Torculus (2p3p2p)",                     c: "2p3p2p" },
        { t: "Torculus with lines (2p24x4p24x2p)",    c: "2p24x4p24x2p" },
        { t: "Porrectus (4p53R4P)",                   c: "4p53R4P" },
        { t: "Porrectus (35X53R4P)",                  c: "35X53R4P" },
        { t: "Liquescent, descending (4L3l)",         c: "4L3l" },
        { t: "Liquescent, ascending (6k7K)",          c: "6k7K" },
        { t: "Liquescent with line (1k15x5K)",        c: "1k15x5K" },
        { t: "Liquescent with lines (57X7L75x5l)",    c: "57X7L75x5l" },
        { t: "Verse, response, antiphon (VV RR AA)",  c: "VV RR AA" },
        { t: "Porrectus with lines (24x41R15x5P)",    c: "24x41R15x5P" },
        { t: "Liquescent (13X3L2l)",                  c: "13X3L2l" },
        { t: "Liquescent, ascending (3k4K)",          c: "3k4K" },
        { t: "Liquescent with inclinati (5v4N3N)",    c: "5v4N3N" },
        { t: "Quilisma (2p3q4P)",                     c: "2p3q4P" },
        { t: "Climacus (5v'4n3n)",                    c: "5v'4n3n" },
        { t: "Oriscus, strophicus, hollow (5o 5O 5s 5w)", c: "5o 5O 5s 5w" },
        { t: "Flat and natural (4b 4a)",              c: "4b 4a" },
        { t: "Bars (+ ; | ||)",                       c: "+ ; | ||" }
    ]

    property bool settingsOpen: false
    // pitches of the sung syllables (from a gabc import), for the singing score
    property var melody: []
    QtObject { id: joinBox; property bool checked: true }

    FileIO { id: cfg }
    FileIO { id: txtFile }

    // ------------------------------------------------- save / load the text lines
    function savePath(url) {
        var p = urlToPath(url);
        if (!/\.[A-Za-z0-9]+$/.test(p)) p += ".txt";
        return p;
    }

    // MuseScore only lets a plugin write inside its own folders (Scores, Templates, Styles, the
    // MuseScore documents folder, the temp folder). Anywhere else the file goes to the Scores folder.
    function writeUserFile(path, text) {
        var res = { ok: false, path: path, moved: false };
        txtFile.source = path;
        var allowed = true;
        try { allowed = txtFile.isPathWriteable(path); } catch (e0) { allowed = true; }    // older MuseScore: no check
        if (allowed) {
            res.ok = txtFile.write(text);
            if (res.ok) return res;
        }
        var dir = startFolder();
        if (!dir || !dir.length) return res;
        var name = path.replace(/^.*[\\\/]/, "");
        var tries = [dir.replace(/[\\\/]+$/, ""), dir.replace(/[\\\/]+$/, "").replace(/[\\\/]Scores$/i, "")];
        for (var t = 0; t < tries.length; t++) {
            var alt = tries[t] + "/" + name;
            txtFile.source = alt;
            res.path = alt; res.moved = true;
            res.ok = txtFile.write(text);
            if (res.ok) return res;
        }
        return res;
    }
    function reportWrite(res, what) {
        if (!res.ok) { log("Could not write " + res.path); return; }
        log(what + ": " + res.path);
        if (res.moved) log("MuseScore only lets plugins write inside its own folders, so the file was put in your Scores folder. Move it where you want it.");
    }
    function startFolder() {
        var f = "";
        try { f = txtFile.userProjectsPath(); } catch (e) { f = ""; }          // newer MuseScore
        if (f && f.length) return ("" + f).replace(/\\/g, "/");
        // from the plugin's own place: <Documents>/MuseScore4/Plugins/... -> <Documents>/MuseScore4/Scores
        var m = cfgPath().replace(/\\/g, "/").match(/^(.*\/MuseScore4)\//i);
        if (m) return m[1] + "/Scores";
        try { return txtFile.homePath() + "/Documents/MuseScore4/Scores"; } catch (e2) { return ""; }
    }
    function openDialog(dlg) {
        var f = startFolder();
        if (f.length) dlg.folder = f.replace(/\/+$/, "") + "/";   // trailing slash: otherwise the last folder name is taken as a file name
        log("(start folder for the dialog: " + (f.length ? f : "none found") + ")");
        dlg.open();
    }

    function saveText(url) {
        try {
            var res = writeUserFile(savePath(url), "Caeciliae chant text v1\n[codes]\n" + codeField.text.replace(/[\r\n]+/g, "")
                                   + "\n[words]\n" + lyricsField.text.replace(/[\r\n]+/g, " ") + "\n"
                                   + (melody.length ? "[melody]\n" + JSON.stringify(melody) + "\n" : "")
                                   + "[title]\n" + titleField.text + "\n");
            reportWrite(res, "Saved");
        } catch (e) { log("Save: " + e); }
    }

    function loadText(url) {
        try {
            txtFile.source = urlToPath(url);
            var lines = ("" + txtFile.read()).split(/\r?\n/);
            var mode = "", code = "", words = "", mel = "", ttl = "";
            for (var i = 0; i < lines.length; i++) {
                var ln = lines[i];
                if (ln === "[codes]") { mode = "c"; continue; }
                if (ln === "[words]") { mode = "w"; continue; }
                if (ln === "[melody]") { mode = "m"; continue; }
                if (ln === "[title]") { mode = "t"; continue; }
                if (mode === "c") code += ln;
                else if (mode === "w") words += (words.length ? " " : "") + ln;
                else if (mode === "m") mel += ln;
                else if (mode === "t" && ln.length) ttl = ln;
            }
            if (!mode.length) { log("Not a chant text file: " + txtFile.source); return; }
            codeField.text = code;
            lyricsField.text = words.trim();
            titleField.text = ttl;
            melody = [];
            if (mel.length) { try { melody = JSON.parse(mel); } catch (em) { melody = []; } }
            saveCfg();
            log("Loaded " + txtFile.source);
        } catch (e) { log("Load: " + e); }
    }

    FileDialog {
        id: saveDialog
        title: "Save the chant text"
        type: FileDialog.Save
        onAccepted: chantRoot.saveText(filePath)
    }
    FileDialog {
        id: loadDialog
        title: "Load a chant text"
        type: FileDialog.Load
        onAccepted: chantRoot.loadText(filePath)
    }

    // ------------------------------------------------- gabc import
    // converts gabc text to the neume codes and words lines used here
    // gabc -> Caeciliae chant codes + words.  opts: {breakMode:0..3, minSyl:int, maxSyl:int}
    // returns {codes, words, warnings:[], name}
    // gabc -> Caeciliae chant codes + words.  opts: {breakMode:0..3, minSyl:int, maxSyl:int}
    // returns {codes, words, warnings:[], name}
    // gabc -> Caeciliae chant codes + words.  opts: {breakMode:0..3, minSyl:int, maxSyl:int}
    // returns {codes, words, warnings:[], name}
    // gabc -> Caeciliae chant codes + words.  opts: {breakMode 0 width / 1 z only / 2 full bars / 3 half+full / 4 every bar, lineWidth, measure(code,word), minSyl, maxSyl}
    // returns {codes, words, warnings:[], name}
    // gabc -> Caeciliae chant codes + words.  opts: {breakMode 0 width / 1 z only / 2 full bars / 3 half+full / 4 every bar, lineWidth, measure(code,word), minSyl, maxSyl}
    // returns {codes, words, warnings:[], name}
    function gabcConvert(src, opts) {
        opts = opts || {};
        var breakMode = opts.breakMode === undefined ? 3 : opts.breakMode;
        var minSyl = opts.minSyl === undefined ? 6 : opts.minSyl;
        var maxSyl = opts.maxSyl === undefined ? 0 : opts.maxSyl;
        var warnings = [];
        function warn(s) { if (warnings.indexOf(s) < 0) warnings.push(s); }

        var HCH = "BA0123456789Z";                      // a..m (a = "B", b = "A", c = "0", d = "1" ... j = "7", k = "8", l = "9", m = "Z")
        function H(l) { return HCH.charAt(Math.max(0, Math.min(12, l))); }

        // ---- header / body
        src = ("" + src).replace(/\r\n?/g, "\n");
        var name = "";
        var body = src;
        var hp = src.search(/^%%\s*$/m);
        if (hp >= 0) {
            var head = src.substring(0, hp);
            body = src.substring(hp).replace(/^%%\s*\n?/, "");
            var nm = head.match(/^name:\s*([^;\n]*)/m);
            if (nm) name = nm[1].trim();
            var sl = head.match(/^staff-lines:\s*(\d)/m);
            if (sl && sl[1] !== "4") warn("staff-lines: " + sl[1] + " (the template staff has 4 lines)");
        }
        body = body.replace(/%[^\n]*/g, "").replace(/\n/g, " ");

        // ---- tokenise: text(notes) groups
        var groups = [];
        var i = 0, n = body.length;
        while (i < n) {
            var p = body.indexOf("(", i);
            if (p < 0) break;
            var q = p + 1, depth = 1;
            // notes end at the next ")" (brackets may hold text, skip them)
            var notes = "";
            while (q < n) {
                var ch = body.charAt(q);
                if (ch === "[") { var e = body.indexOf("]", q); if (e < 0) e = n - 1; q = e + 1; continue; }
                if (ch === ")") break;
                notes += ch; q++;
            }
            groups.push({ text: body.substring(i, p), notes: notes });
            i = q + 1;
        }

        function cleanText(t) {
            t = t.replace(/<sp>\s*V\/\s*<\/sp>/g, "℣").replace(/<sp>\s*R\/\s*<\/sp>/g, "℟")
                 .replace(/<sp>\s*A\/\s*<\/sp>/g, "Ɐ".length ? "A/" : "A/")
                 .replace(/<sp>\s*'ae\s*<\/sp>/g, "ǽ").replace(/<sp>\s*'oe\s*<\/sp>/g, "œ́")
                 .replace(/<v>\s*\{?\\ae\}?\s*<\/v>/g, "æ").replace(/<v>\s*\{?\\oe\}?\s*<\/v>/g, "œ")
                 .replace(/<[^>]*>/g, "").replace(/\[[^\]]*\]/g, "").replace(/[{}]/g, "");
            return t;
        }

        // ---- note-string parsing
        function parseNotes(s, out) {
            // out: array of items {k:"clef"|"bar"|"neume"|"break"|"acc", ...}
            var neume = [], pos = 0, len = s.length;
            var pendingAcc = null;
            function flush() { if (neume.length) { out.push({ k: "neume", notes: neume }); neume = []; } }
            function digits() { var d = ""; while (pos < len && /[0-9]/.test(s.charAt(pos))) d += s.charAt(pos++); return d; }
            while (pos < len) {
                var c = s.charAt(pos);
                // clef
                var cm = (pos === 0 || s.charAt(pos - 1) === "@") ? s.substring(pos).match(/^([cf])(b?)([1-4])(?![0-9a-z])/) : null;
                if (cm && neume.length === 0) {
                    out.push({ k: "clef", type: cm[1], flat: cm[2] === "b", line: parseInt(cm[3], 10) });
                    pos += cm[0].length;
                    if (s.charAt(pos) === "@") pos++;
                    continue;
                }
                if (c === "/" ) { flush(); pos++; while (s.charAt(pos) === "/") pos++; continue; }
                if (c === " " || c === "!" || c === "@") { pos++; continue; }
                if (c === "z" || c === "Z") { flush(); pos++; var zd = digits(); if (zd === "0") { /* mid-line custos */ } else out.push({ k: "break" }); continue; }
                // bars
                if (c === ":" || c === ";" || c === "," || c === "`") {
                    flush();
                    var b = c; pos++;
                    if (c === ":") { while (s.charAt(pos) === ":") { b += ":"; pos++; } }
                    digits();
                    if (s.charAt(pos) === "'" && c === ",") pos++;
                    out.push({ k: "bar", g: b });
                    continue;
                }
                if (c === "+" ) { pos++; continue; }              // manual custos / forced
                if (c === "-" ) { pos++; continue; }              // initio debilis
                if (/[a-m]/.test(c) || /[A-M]/.test(c)) {
                    var inc = /[A-M]/.test(c);
                    var l = c.toLowerCase().charCodeAt(0) - 97;
                    pos++;
                    // accidental written like a note: x / y / # right after the letter
                    var nc = s.charAt(pos);
                    if (nc === "x" || nc === "y" || nc === "#") {
                        pos++;
                        out.push({ k: "acc", l: l, t: nc });
                        continue;
                    }
                    var note = { l: l, inc: inc, v: false, s: 0, w: false, o: 0, liq: "", dots: 0, ep: 0, ic: 0 };
                    if (inc && /[012]/.test(s.charAt(pos))) pos++;   // G0 G1 G2
                    neume.push(note);
                    continue;
                }
                // modifiers act on the last note
                var last = neume.length ? neume[neume.length - 1] : null;
                if (!last) { pos++; continue; }
                if (c === ".") { last.dots++; pos++; digits(); continue; }
                if (c === "'") { pos++; var d1 = digits(); last.ic = d1 === "1" ? 2 : 1; continue; }
                if (c === "_") { pos++; var d2 = digits(); last.ep = d2 === "0" ? 1 : 2; continue; }
                if (c === "v" || c === "V") { last.v = true; pos++; continue; }
                if (c === "s") { last.s++; pos++; continue; }
                if (c === "w") { last.w = true; pos++; continue; }
                if (c === "o" || c === "O") { pos++; var d3 = digits(); last.o = d3 === "1" ? 2 : (d3 === "0" ? 1 : 3); continue; }
                if (c === "~" || c === "<" || c === ">") { last.liq = c; pos++; continue; }
                if (c === "q" || c === "r" || c === "R") { pos++; digits(); continue; }
                pos++;
            }
            flush();
        }

        // ---- glyph code of one neume
        function marks(nt) {
            var r = "", h = H(nt.l), d;
            for (d = 0; d < nt.dots; d++) r += h + ".";
            if (nt.ep) r += h + (nt.ep === 1 ? "h" : "H");
            if (nt.ic) r += h + (nt.ic === 2 ? "I" : "i");
            return r;
        }
        function shape(nt, next) {
            if (nt.inc) return "n";
            if (nt.w) return "q";
            if (nt.o) return (nt.o === 2 || (nt.o === 3 && next && next.l > nt.l)) ? "O" : "o";
            if (nt.s) return "s";
            if (nt.v) return "v";
            return "p";
        }
        function glyph(nt, next) {
            var sh = shape(nt, next), r = "", cnt = nt.s > 1 ? nt.s : 1, j;
            for (j = 0; j < cnt; j++) r += H(nt.l) + sh;
            return r + marks(nt);
        }
        // connecting line between two pitches; none when the notes are next to each other.
        // X (longer) when a 2-step line would otherwise end on a staff line
        function line(a, b, big) {
            var lo = Math.min(a, b), hi = Math.max(a, b);
            if (hi - lo < 2) return "";
            if (big === undefined) big = (hi - lo === 2 && lo % 2 === 1);
            return H(lo) + H(hi) + (big ? "X" : "x");
        }
        function anyMarks(ns) { for (var j = 0; j < ns.length; j++) if (ns[j].dots || ns[j].ep || ns[j].ic) return true; return false; }

        function glyphCodeOld(ns, nextSingleLower) {
            var k = ns.length, j, r = "";
            if (k === 1) {
                var a = ns[0];
                if (!a.v && !a.s && !a.w && !a.o && !a.inc && nextSingleLower) a = { l: a.l, inc: false, v: true, s: 0, w: false, o: 0, liq: a.liq, dots: a.dots, ep: a.ep, ic: a.ic };
                return glyph(a, null);
            }
            // climacus: a virga/punctum followed by inclinati
            var allInc = true;
            for (j = 1; j < k; j++) if (!ns[j].inc) allInc = false;
            if (allInc && !ns[0].inc) {
                r = H(ns[0].l) + "v" + marks(ns[0]) + "'";
                for (j = 1; j < k; j++) r += H(ns[j].l) + ((j === k - 1 && ns[j].liq) ? "N" : "n") + marks(ns[j]);
                return r;
            }
            var lastN = ns[k - 1], prev = ns[k - 2];
            // liquescent end
            if (lastN.liq && !lastN.inc) {
                var up = lastN.l > prev.l, same = lastN.l === prev.l;
                var pre = ns.slice(0, k - 2);
                var gap = Math.abs(lastN.l - prev.l);
                var head = "";
                if (pre.length === 1 && pre[0].l < prev.l && !anyMarks(pre) && !up) {
                    head = (prev.l - pre[0].l >= 2) ? line(pre[0].l, prev.l) : glyph(pre[0], null);
                } else {
                    for (j = 0; j < pre.length; j++) {
                        head += glyph(pre[j], ns[j + 1]);
                        var nx = ns[j + 1];
                        head += line(pre[j].l, nx.l);
                    }
                }
                if (same) return head + glyph(prev, null) + glyph(lastN, null);
                if (up) return head + H(prev.l) + "k" + marks(prev) + (gap >= 2 ? line(prev.l, lastN.l, false) : "") + H(lastN.l) + "K" + marks(lastN);
                return head + H(prev.l) + "L" + marks(prev) + (gap >= 2 ? line(prev.l, lastN.l, false) : "") + H(lastN.l) + "l" + marks(lastN);
            }
            var anyW = false;
            for (j = 0; j < k; j++) if (ns[j].w) anyW = true;
            if (k === 2 && !anyW) {
                var A = ns[0], B = ns[1];
                if (A.l === B.l) return glyph(A, null) + glyph(B, null);
                if (B.l > A.l) return H(A.l) + H(B.l) + "P" + marks(A) + marks(B);
                if (!anyMarks(ns) && !A.v && !A.s && !B.s) return H(A.l) + H(B.l) + "C";
                return H(A.l) + "c" + marks(A) + H(B.l) + "p" + marks(B);
            }
            // quilisma pes: low, quilisma, high
            if (k === 3 && ns[1].w && ns[0].l < ns[1].l && ns[1].l < ns[2].l)
                return H(ns[0].l) + "p" + marks(ns[0]) + H(ns[1].l) + "q" + marks(ns[1]) + H(ns[2].l) + "P" + marks(ns[2]);
            // porrectus: high, low, up
            if (k === 3 && ns[0].l > ns[1].l && ns[2].l > ns[1].l && !anyW) {
                r = H(ns[1].l) + H(ns[0].l) + "X" + H(ns[0].l) + H(ns[1].l) + "R";
                r += line(ns[1].l, ns[2].l);
                return r + H(ns[2].l) + "P" + marks(ns[0]) + marks(ns[1]) + marks(ns[2]);
            }
            // torculus resupinus: up, down (slash), up
            if (k === 4 && ns[0].l < ns[1].l && ns[1].l > ns[2].l && ns[3].l > ns[2].l && !anyW) {
                r = (ns[1].l - ns[0].l === 1) ? H(ns[0].l) + "p" : line(ns[0].l, ns[1].l);
                r += H(ns[1].l) + H(ns[2].l) + "R";
                if (ns[3].l - ns[2].l >= 2) r += line(ns[2].l, ns[3].l);
                return r + H(ns[3].l) + "P" + marks(ns[0]) + marks(ns[1]) + marks(ns[2]) + marks(ns[3]);
            }
            // generic: a punctum per note, lines between different heights
            for (j = 0; j < k; j++) {
                r += glyph(ns[j], ns[j + 1]);
                if (j < k - 1 && ns[j + 1].l !== ns[j].l) r += line(ns[j].l, ns[j + 1].l);
            }
            return r;
        }


        // Gregorio's own glyph determination (src/gabc/gabc-glyphs-determination.c):
        // which notes of one gabc element belong to the same glyph
        function segment(ns) {
            var glyphs = [], cur = null, lastP = null, j;
            function startNew(nt, t) { cur = { t: t || "P", notes: [nt] }; glyphs.push(cur); }
            function normalFirst(g) { var f = g.notes[0]; return !f.inc && !f.w && !f.o && !f.v && !f.s; }
            for (j = 0; j < ns.length; j++) {
                var n = ns[j], pp = n.l;
                var plain = !n.inc && !n.w && !n.o && !n.v && !n.s;
                if (lastP !== null && Math.abs(pp - lastP) > 5) cur = null;
                if (n.inc) {
                    if (cur && cur.t === "I" && pp !== lastP) cur.notes.push(n);
                    else startNew(n, "I");
                } else if (!plain) {
                    startNew(n, (n.w || n.o) ? "P" : "V");
                } else if (!cur || pp === lastP) {
                    startNew(n, "P");
                } else if (cur.t === "P") {
                    cur.t = pp > lastP ? "POD" : "FLX"; cur.notes.push(n);
                } else if (cur.t === "POD") {
                    if (pp > lastP) { if (normalFirst(cur)) { cur.t = "SCAN"; cur.notes.push(n); cur = null; } else startNew(n, "P"); }
                    else { cur.t = "TOR"; cur.notes.push(n); }
                } else if (cur.t === "FLX") {
                    if (pp > lastP) { if (normalFirst(cur)) { cur.t = "POR"; cur.notes.push(n); } else startNew(n, "P"); }
                    else if (n.liq === "~") { cur.t = "ANC"; cur.notes.push(n); cur = null; }
                    else startNew(n, "P");
                } else if (cur.t === "TOR") {
                    if (pp > lastP) { cur.t = "TRS"; cur.notes.push(n); }
                    else if (n.liq === "~") { cur.t = "TLQ"; cur.notes.push(n); cur = null; }
                    else startNew(n, "P");
                } else if (cur.t === "TRS") {
                    if (pp > lastP) startNew(n, "P");
                    else { cur.t = "TRF"; cur.notes.push(n); cur = null; }
                } else if (cur.t === "POR") {
                    if (pp > lastP) startNew(n, "P");
                    else { cur.t = "PRF"; cur.notes.push(n); cur = null; }
                } else startNew(n, "P");
                lastP = pp;
            }
            return glyphs;
        }
        function glyphCode(g, nextSingleLower) {
            var ns = g.notes, k = ns.length, j, r;
            if (g.t === "I") {
                r = "";
                for (j = 0; j < k; j++) r += H(ns[j].l) + ((j === k - 1 && ns[j].liq) ? "N" : "n") + marks(ns[j]);
                return r;
            }
            if ((g.t === "PRF" || g.t === "TRF") && !ns[k - 1].liq) {
                var head = glyphCodeOld(ns.slice(0, k - 1), false);
                return head + line(ns[k - 2].l, ns[k - 1].l) + glyph(ns[k - 1], null);
            }
            if (g.t === "POD" && ns[0].w && !ns[1].liq)
                return H(ns[0].l) + "q" + marks(ns[0]) + H(ns[1].l) + "P" + marks(ns[1]);
            return glyphCodeOld(ns, nextSingleLower);
        }
        function neumeCode(ns, nextSingleLower) {
            var gl = segment(ns), parts = "", j, glue = true;
            for (j = 0; j < gl.length; j++) {
                var g = gl[j], nx = gl[j + 1];
                if (!glue) parts += "=";          // Gregorio puts a neumatic cut between glyphs
                glue = false;
                if (nx && nx.t === "I" && g.notes.length === 1 && g.t !== "I") {
                    var n0 = g.notes[0];
                    parts += H(n0.l) + "v" + marks(n0) + "'";
                    glue = true;
                    continue;
                }
                parts += glyphCode(g, nextSingleLower && gl.length === 1);
            }
            return parts;
        }

        function groupCode(neumes) {
            var parts = [];
            for (var j = 0; j < neumes.length; j++) {
                var nx = neumes[j + 1];
                var lower = !!(nx && nx.notes[0].l < neumes[j].notes[neumes[j].notes.length - 1].l);
                parts.push(neumeCode(neumes[j].notes, lower && neumes[j].notes.length === 1));
            }
            return parts.join("=");
        }

        // ---- assemble syllables
        var syl = [];            // {kind:"clef"|"bar"|"notes"|"break"|"sign", code, raw, mel}
        var pendingAcc = "";
        function barCode(g) {
            if (g === "::" || g.length > 1 && g.charAt(0) === ":") return "||";
            if (g === ":") return "|";
            if (g === ";") return ";";
            if (g === ",") return "+";
            if (g === "`") return ",";
            return ";";
        }
        // pitch state for the singing notes: the clef, and the flats that are in force
        var clefT = "c", clefIdx = 9, clefFlat = false, flats = {};
        function melOf(ns) {
            var r = [], j, c, nt, cnt, dd, alt, k2;
            for (j = 0; j < ns.length; j++) {
                nt = ns[j];
                dd = (clefT === "c" ? 28 : 31) + (nt.l - clefIdx);        // diatonic number, C4 = 28
                alt = 0;
                if (flats[nt.l] === true) alt = -1;
                else if (flats[nt.l] === undefined && clefFlat && (dd % 7) === 6) alt = -1;
                cnt = nt.s > 1 ? nt.s : 1;
                for (k2 = 0; k2 < cnt; k2++) r.push([dd, alt, nt.dots ? 2 : 1]);
            }
            return r;
        }
        var neumes = [], melAcc = [], raw = "";
        function flushNotes() {
            if (neumes.length) syl.push({ kind: "notes", code: accPrefix() + groupCode(neumes), raw: raw, mel: melAcc });
            raw = ""; neumes = []; melAcc = [];
        }
        function accPrefix() { var r = pendingAcc.length ? pendingAcc + "=" : ""; pendingAcc = ""; return r; }
        for (var gi = 0; gi < groups.length; gi++) {
            var g = groups[gi];
            var items = [];
            parseNotes(g.notes, items);
            raw = cleanText(g.text);
            if (/^\s/.test(raw)) flats = {};
            var signOnly = raw.replace(/\s+/g, "");
            if (signOnly === "℣" || signOnly === "℟") {
                syl.push({ kind: "sign", code: signOnly === "℣" ? "VV" : "RR" });
                raw = "​";
                if (g.notes.trim() === "") continue;
            }
            neumes = []; melAcc = [];
            var t;
            for (t = 0; t < items.length; t++) {
                var it = items[t];
                if (it.k === "neume") {
                    neumes.push(it);
                    melAcc = melAcc.concat(melOf(it.notes));
                } else if (it.k === "acc") {
                    // accidental goes in front of the next neume (own glyph, only between lines)
                    var hh = H(it.l);
                    if (it.l % 2 === 1) warn("An accidental sits on a line (pitch " + String.fromCharCode(97 + it.l) + "); the font only has them between the lines.");
                    if (it.t === "#") warn("Sharps are not available; sharp skipped.");
                    else { pendingAcc += hh + (it.t === "x" ? "b" : "a"); flats[it.l] = (it.t === "x"); }
                } else if (it.k === "clef") {
                    flushNotes();
                    var dig = String(2 * it.line - 1);
                    var cc;
                    if (it.type === "f") { if (it.line < 3) { warn("Fa clef on line " + it.line + " is not available; used line 3."); dig = "5"; } cc = dig + "f"; }
                    else cc = dig + "d";
                    clefT = it.type; clefIdx = 3 + 2 * (it.line - 1); clefFlat = it.flat; flats = {};
                    if (it.flat) warn("Clef with flat (cb/fb): the flat is not shown.");
                    syl.push({ kind: "clef", code: cc });
                } else if (it.k === "bar") {
                    flushNotes();
                    flats = {};
                    syl.push({ kind: "bar", code: "=" + barCode(it.g) + "=", g: it.g });
                } else if (it.k === "break") {
                    flushNotes();
                    syl.push({ kind: "break" });
                }
            }
            flushNotes();
        }

        // merge note groups without text into the previous syllable
        var merged = [], si;
        for (si = 0; si < syl.length; si++) {
            var sy = syl[si];
            if (sy.kind === "notes" && /^\s*$/.test(sy.raw) && merged.length && merged[merged.length - 1].kind === "notes") {
                merged[merged.length - 1].code += "=" + sy.code;
                merged[merged.length - 1].mel = merged[merged.length - 1].mel.concat(sy.mel);
                continue;
            }
            merged.push(sy);
        }
        syl = merged;

        // words: a syllable continues the word of the previous one when its text does not start with a space
        var codes = [], words = [], lastNotes = -1;
        var out = [];
        for (si = 0; si < syl.length; si++) {
            var s0 = syl[si];
            if (s0.kind === "notes") {
                var txt = s0.raw;
                var begins = /^\s/.test(txt) || lastNotes < 0;
                var wd = txt.replace(/\s+/g, " ").trim();
                wd = wd.replace(/-$/, "").replace(/\s+([:;!?])$/, "$1");
                if (!wd.length) wd = "​";
                out.push({ code: s0.code, word: wd, begins: begins, kind: "notes", mel: s0.mel });
                lastNotes = si;
            } else out.push({ code: s0.code || "", word: "", begins: false, kind: s0.kind, g: s0.g });
        }
        // hyphen on syllables whose word continues
        var idxN = [], a;
        for (si = 0; si < out.length; si++) if (out[si].kind === "notes") idxN.push(si);
        for (a = 0; a < idxN.length; a++) {
            var cur = out[idxN[a]], nxt = a + 1 < idxN.length ? out[idxN[a + 1]] : null;
            if (nxt && !nxt.begins && nxt.word.length) cur.word += "-";
        }

        // line breaks
        var before = gabcBreaks(out, { mode: breakMode, lineWidth: opts.lineWidth || 0, measure: opts.measure, minSyl: minSyl, maxSyl: maxSyl });
        var res = [], melody = [];
        for (si = 0; si < out.length; si++) {
            if (before[si] && res.length && res[res.length - 1].code !== "#") res.push({ code: "#", word: "", kind: "line" });
            if (out[si].kind === "break") continue;
            res.push(out[si]);
        }
        while (res.length && res[res.length - 1].code === "#") res.pop();
        for (si = 0; si < res.length; si++) {
            codes.push(res[si].code);
            if (res[si].kind === "notes") { words.push(res[si].word); melody.push(res[si].mel); }
        }
        return { codes: codes.join("\\"), words: words.join("\\"), warnings: warnings, name: name, melody: melody };
    }

    // where to put the line breaks in a list of items {kind:"notes"|"bar"|"clef"|"sign"|"break"|"custos", code, word, begins, g}
    // opts: mode 0 = by width (lineWidth, measure(code, word)), 1 = at "break" items only, 2 = also at full bars,
    // 3 = also at half bars, 4 = also at every bar; minSyl/maxSyl for the bar modes.
    // returns before[i] = true when a line break goes in front of item i ("break" items set before[i + 1])
    function gabcBreaks(seq, opts) {
        var n = seq.length, before = [], i, j;
        var mode = opts.mode, L = opts.lineWidth || 0, minSyl = opts.minSyl || 1, maxSyl = opts.maxSyl || 0;
        for (i = 0; i <= n; i++) before.push(false);
        function barOk(g) {
            if (!g) return false;
            if (g === "::" || (g.charAt(0) === ":" && g.length > 1)) return mode >= 2;
            if (g === ":") return mode >= 2;
            if (g.charAt(0) === ";") return mode >= 3;
            if (g.charAt(0) === "," || g === "`") return mode >= 4;
            return false;
        }
        if (mode === 0 && L > 0 && opts.measure) {
            var wd = [];
            for (i = 0; i < n; i++) wd.push(seq[i].kind === "break" ? 0 : opts.measure(seq[i].code, seq[i].word));
            var start = 0;
            while (start < n) {
                var w = 0, lastBar = -1, wBar = 0, lastWord = -1, cut = -1;
                for (j = start; j < n; j++) {
                    var e = seq[j];
                    if (e.kind === "break") { if (j + 1 < n) before[j + 1] = true; cut = j + 1; break; }
                    if (e.kind === "custos") { cut = j + 1; break; }
                    if (e.kind === "notes" && e.begins && j > start) lastWord = j;
                    if (w + wd[j] > L && j > start) {
                        if (lastBar > start && wBar >= 0.5 * L) cut = lastBar;
                        else if (lastWord > start) cut = lastWord;
                        else cut = j;
                        before[cut] = true;
                        break;
                    }
                    w += wd[j];
                    if (e.kind === "bar") { lastBar = j + 1; wBar = w; }
                }
                if (cut < 0) break;
                start = cut;
            }
        } else {
            var count = 0;
            for (i = 0; i < n; i++) {
                var e2 = seq[i];
                if (e2.kind === "break") { if (count > 0 && i + 1 < n) before[i + 1] = true; count = 0; continue; }
                if (e2.kind === "custos") { count = 0; continue; }
                if (e2.kind === "notes") count++;
                if (e2.kind === "bar" && barOk(e2.g) && count >= minSyl && i < n - 1) { before[i + 1] = true; count = 0; }
                else if (maxSyl > 0 && e2.kind === "notes" && count >= maxSyl && i < n - 1) {
                    var nx = seq[i + 1];
                    if (nx.kind === "notes" ? nx.begins : true) { before[i + 1] = true; count = 0; }
                }
            }
        }
        return before;
    }

    // the melody as a MusicXML file (for singing / export), independent of the engraving.
    // mel: per sung syllable a list of [diatonic number (C4 = 28), alteration, length (1 or 2 eighths)]
    // sylls: per sung syllable {text, syllabic}; opts: title, low (an octave lower), tempo
    function gabcSingingXml(mel, sylls, opts) {
        opts = opts || {};
        var steps = ["C", "D", "E", "F", "G", "A", "B"];
        var perBar = 8;                    // eighths in a bar of 4/4 (divisions = 2 per quarter)
        function esc(t) { return ("" + t).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;"); }
        var ev = [], i, j;
        for (i = 0; i < mel.length; i++) {
            for (j = 0; j < mel[i].length; j++) {
                var m = mel[i][j];
                ev.push({ d: m[0], alt: m[1], len: m[2], lyric: (j === 0 && sylls[i]) ? sylls[i] : null });
            }
        }
        var x = [];
        x.push('<?xml version="1.0" encoding="UTF-8"?>');
        x.push('<!DOCTYPE score-partwise PUBLIC "-//Recordare//DTD MusicXML 3.1 Partwise//EN" "http://www.musicxml.org/dtds/partwise.dtd">');
        x.push('<score-partwise version="3.1">');
        x.push('<work><work-title>' + esc(opts.title || "Chant") + '</work-title></work>');
        x.push('<part-list><score-part id="P1"><part-name>Voice</part-name></score-part></part-list>');
        x.push('<part id="P1">');
        var pos = 0, bar = 0, open = false;
        function startBar() {
            bar++;
            x.push('<measure number="' + bar + '">');
            if (bar === 1) {
                x.push('<attributes><divisions>2</divisions><key><fifths>0</fifths></key><time><beats>4</beats><beat-type>4</beat-type></time>'
                       + '<clef><sign>G</sign><line>2</line>' + (opts.low ? '<clef-octave-change>-1</clef-octave-change>' : '') + '</clef></attributes>');
                x.push('<direction placement="above"><direction-type><metronome><beat-unit>quarter</beat-unit><per-minute>' + (opts.tempo || 90) + '</per-minute></metronome></direction-type><sound tempo="' + (opts.tempo || 90) + '"/></direction>');
            }
            open = true; pos = 0;
        }
        function endBar(last) {
            if (last) x.push('<barline location="right"><bar-style>light-heavy</bar-style></barline>');
            x.push('</measure>');
            open = false;
        }
        function noteXml(e, len, tieStart, tieStop, withLyric) {
            var oct = Math.floor(e.d / 7) - (opts.low ? 1 : 0);
            var s2 = '<note><pitch><step>' + steps[((e.d % 7) + 7) % 7] + '</step>' + (e.alt ? '<alter>' + e.alt + '</alter>' : '') + '<octave>' + oct + '</octave></pitch>';
            s2 += '<duration>' + len + '</duration>';
            if (tieStop) s2 += '<tie type="stop"/>';
            if (tieStart) s2 += '<tie type="start"/>';
            s2 += '<voice>1</voice><type>' + (len === 2 ? 'quarter' : 'eighth') + '</type>';
            if (tieStart || tieStop) s2 += '<notations>' + (tieStop ? '<tied type="stop"/>' : '') + (tieStart ? '<tied type="start"/>' : '') + '</notations>';
            if (withLyric && e.lyric && e.lyric.text.length) {
                s2 += '<lyric number="1"><syllabic>' + e.lyric.syllabic + '</syllabic><text>' + esc(e.lyric.text) + '</text></lyric>';
            }
            return s2 + '</note>';
        }
        for (i = 0; i < ev.length; i++) {
            var e = ev[i];
            if (!open) startBar();
            if (pos + e.len <= perBar) {
                x.push(noteXml(e, e.len, false, false, true));
                pos += e.len;
                if (pos === perBar) endBar(false);
            } else {
                // a long note across the bar line: two tied notes
                var first = perBar - pos, second = e.len - first;
                x.push(noteXml(e, first, true, false, true));
                endBar(false);
                startBar();
                x.push(noteXml(e, second, false, true, false));
                pos += second;
            }
        }
        if (open) {
            while (pos < perBar) { x.push('<note><rest/><duration>1</duration><voice>1</voice><type>eighth</type></note>'); pos++; }
            endBar(true);
        } else if (bar > 0) {
            // the last bar was full: put the final bar line into it
            x[x.length - 1] = '<barline location="right"><bar-style>light-heavy</bar-style></barline></measure>';
        }
        x.push('</part>');
        x.push('</score-partwise>');
        return x.join("\n");
    }

    // the melody of a typed code line (same result format as the gabc import): [diatonic C4 = 28, alteration, length] per sung syllable
    function chantCodesMelody(codeStr, wordsStr) {
        var HCH = "BA0123456789Z";
        var pieces = ("" + codeStr).replace(/[\r\n]+/g, "").split("\\");
        var words = ("" + (wordsStr || "")).replace(/[\r\n]+/g, " ").split("\\").map(function (w) { return w.trim(); })
                        .filter(function (w) { return w.length > 0; });
        var clefT = "c", clefIdx = 9, flats = {}, mel = [], k = 0, i, p;
        function isH(ch) { return ch !== undefined && ch !== "" && HCH.indexOf(ch) >= 0; }
        for (p = 0; p < pieces.length; p++) {
            var c = pieces[p].replace(/VV|RR|AA/g, "");
            if (c.trim() === "#" || /^\s*[0-9ZAB]u\s*$/.test(c)) continue;
            var hasN = /[pvnqwsoOPCRLlKkN]/.test(c);
            if (hasN) { if (k > 0 && /-$/.test(words[k - 1] || "") === false) flats = {}; }
            var notes = [], lastH = null, lastTokenNote = false;
            i = 0;
            function addNote(h) {
                var l = HCH.indexOf(h);
                var dd = (clefT === "c" ? 28 : 31) + (l - clefIdx);
                var alt = flats[l] === true ? -1 : 0;
                notes.push({ l: l, m: [dd, alt, 1] });
                lastH = l; lastTokenNote = true;
            }
            while (i < c.length) {
                var ch = c.charAt(i);
                if (ch === "+" || ch === ";" || ch === "|" || ch === ",") { flats = {}; i++; lastTokenNote = false; continue; }
                if (!isH(ch)) { i++; continue; }
                var run = ch, j = i + 1;
                if (isH(c.charAt(j)) && /[PCRxX]/.test(c.charAt(j + 1))) { run += c.charAt(j); j++; }
                var lt = c.charAt(j);
                if (lt === "d" || lt === "f") {
                    clefT = lt === "d" ? "c" : "f";
                    clefIdx = HCH.indexOf(run.charAt(run.length - 1)) + 0;
                    flats = {};
                    lastTokenNote = false;
                } else if ("pvnqwsoOcklKLN".indexOf(lt) >= 0 && lt !== "") {
                    addNote(run.charAt(run.length - 1));
                } else if (lt === "P") {
                    if (run.length === 2) { addNote(run.charAt(0)); addNote(run.charAt(1)); } else addNote(run.charAt(0));
                } else if (lt === "C" || lt === "R") {
                    if (run.length === 2) { addNote(run.charAt(0)); addNote(run.charAt(1)); } else addNote(run.charAt(0));
                } else if (lt === "x" || lt === "X") {
                    var a = HCH.indexOf(run.charAt(0)), b = HCH.indexOf(run.charAt(run.length - 1));
                    var lo = Math.min(a, b), hi = Math.max(a, b);
                    var adjacent = lastTokenNote && (lastH === lo || lastH === hi);
                    if (!adjacent) {
                        var m = c.substring(j + 1).match(/^[=_\-' ]*([0-9ZAB])([0-9ZAB])R/);
                        var stroke = m && Math.min(HCH.indexOf(m[1]), HCH.indexOf(m[2])) === lo && Math.max(HCH.indexOf(m[1]), HCH.indexOf(m[2])) === hi;
                        if (!stroke) addNote(HCH.charAt(lo));
                    }
                    lastTokenNote = !!(lastTokenNote);
                } else if (lt === "b" || lt === "a") {
                    flats[HCH.indexOf(run.charAt(0))] = (lt === "b");
                    lastTokenNote = false;
                } else if (lt === ".") {
                    var l2 = HCH.indexOf(run.charAt(0)), q;
                    for (q = notes.length - 1; q >= 0; q--) if (notes[q].l === l2) { notes[q].m[2] = 2; break; }
                    if (q < 0 && notes.length) notes[notes.length - 1].m[2] = 2;
                }
                i = j + 1;
            }
            if (hasN) { mel.push(notes.map(function (n) { return n.m; })); k++; }
        }
        return mel;
    }

    // a function that measures a syllable (neume code + word) the way the plugin will pad it
    function makeMeasure() {
        mSpace.text = "aa"; var w0 = mSpace.width;
        mSpace.text = "a" + new Array(21).join("\u00A0") + "a";
        var sp1 = (mSpace.width - w0) / 20;
        if (!(sp1 > 0.5)) sp1 = lyricSizeBox.value * 0.25;
        var room = padScaleBox.value / 100, gap = wordGapBox.value * sp1;
        return function (code, word) {
            mNeume.text = code;
            var wn = mNeume.width * room;
            mWord.text = word.replace(/-$/, "");
            var ww = mWord.width;
            return Math.max(wn, ww) + (/-$/.test(word) ? 0 : gap);
        };
    }
    // an editable SpinBox only takes over what was typed when it loses the focus; do it now
    function commitSpin(box) {
        try {
            var v = box.valueFromText(box.contentItem.text, box.locale);
            if (!isNaN(v)) box.value = Math.max(box.from, Math.min(box.to, v));
        } catch (e) {
            var n = parseInt(box.contentItem.text, 10);
            if (!isNaN(n)) box.value = Math.max(box.from, Math.min(box.to, n));
        }
    }
    function lineCapacity() { commitSpin(lineLenBox); return lineLenBox.value / 100 * 260; }

    function importGabc(url) {
        try {
            txtFile.source = urlToPath(url);
            commitSpin(gabcMinBox); commitSpin(gabcMaxBox);
            var r = gabcConvert("" + txtFile.read(), {
                breakMode: gabcBreakBox.currentIndex, minSyl: gabcMinBox.value, maxSyl: gabcMaxBox.value,
                lineWidth: lineCapacity(), measure: makeMeasure() });
            if (!r.codes.length) { log("No gabc notation found in " + txtFile.source); return; }
            codeField.text = r.codes;
            lyricsField.text = r.words;
            melody = r.melody;
            titleField.text = r.name.length ? r.name : "";
            breakBox.checked = true;
            saveCfg();
            if (gabcBreakBox.currentIndex === 1 && r.codes.indexOf("#") < 0) log("This gabc has no z marks, so there are no line breaks. Choose another setting under Line breaks and import again.");
            log("Imported gabc" + (r.name.length ? ": " + r.name : "") + " (" + txtFile.source + ")");
            for (var i = 0; i < r.warnings.length; i++) log("Note: " + r.warnings[i]);
            log("Check the result in the preview: complex neumes are built from the basic shapes and may need touching up. Line breaks: see Settings (gabc import).");
        } catch (e) { log("gabc import: " + e); }
    }

    // put new line breaks (#) in the code line, from the line length in Settings
    function reflowLines() {
        var cs = codeField.text.replace(/[\r\n]+/g, "").split("\\");
        var ws = lyricsField.text.replace(/[\r\n]+/g, " ").split("\\").map(function (w) { return w.trim(); })
                     .filter(function (w) { return w.length > 0; });
        var seq = [], wi = 0, prevCont = false;
        for (var i = 0; i < cs.length; i++) {
            var c = cs[i], t = c.trim();
            if (t === "#") continue;
            if (/^[0-9ZAB]u$/.test(t)) seq.push({ kind: "custos", code: c, word: "" });
            else if (hasNotes(c)) {
                var w = wi < ws.length ? ws[wi++] : "";
                seq.push({ kind: "notes", code: c, word: w, begins: !prevCont });
                prevCont = /-$/.test(w);
            } else if (/^[0-9ZAB][df]$/.test(t)) seq.push({ kind: "clef", code: c, word: "" });
            else seq.push({ kind: "bar", code: c, word: "",
                            g: /\|\|/.test(c) ? "::" : (/\|/.test(c) ? ":" : (/;/.test(c) ? ";" : (/[+,]/.test(c) ? "," : ""))) });
        }
        var before = gabcBreaks(seq, { mode: 0, lineWidth: lineCapacity(), measure: makeMeasure() });
        var outp = [], cnt = 0;
        for (var j = 0; j < seq.length; j++) {
            if (before[j] && outp.length) { outp.push("#"); cnt++; }
            outp.push(seq[j].code);
        }
        codeField.text = outp.join("\\");
        log("Line breaks placed: " + cnt + " (line length " + lineLenBox.value + "%, " + seq.length + " items).");
    }

    // ------------------------------------------------- the singing score (MusicXML)
    function exportSinging(url) {
        try {
            var rowsNow = chantRoot.rows, noteRows = [];
            for (var i = 0; i < rowsNow.length; i++)
                if (!rowsNow[i].br && hasNotes(rowsNow[i].neume || "")) noteRows.push(rowsNow[i]);
            var mel = melody;
            if (!mel.length || mel.length !== noteRows.length) {
                mel = chantCodesMelody(codeField.text, lyricsField.text);
                if (mel.length !== noteRows.length) { log("Could not read the pitches from the code line (" + mel.length + " of " + noteRows.length + " syllables)."); return; }
                log("The pitches were read from the neume codes (" + (melody.length ? "the gabc melody no longer matches the syllables" : "no gabc import") + "). Check the result; complex neumes are read approximately.");
            }
            var sylls = [];
            for (var k = 0; k < noteRows.length; k++) {
                var wd = noteRows[k].word || "";
                var cont = /-$/.test(wd);
                var prevCont = k > 0 && /-$/.test(noteRows[k - 1].word || "");
                sylls.push({ text: wd.replace(/-$/, "").replace(/\u200B/g, ""),
                             syllabic: prevCont ? (cont ? "middle" : "end") : (cont ? "begin" : "single") });
            }
            var xml = gabcSingingXml(mel, sylls, { title: titleField.text.trim() || "Chant", low: singLowBox.currentIndex === 1, tempo: singTempoBox.value });
            var p = urlToPath(url);
            if (!/\.(musicxml|xml)$/i.test(p)) p += ".musicxml";
            var wr = writeUserFile(p, xml);
            reportWrite(wr, "Singing score written");
            if (wr.ok) log("Open it in MuseScore with File > Open.");
        } catch (e) { log("Export: " + e); }
    }
    FileDialog {
        id: xmlDialog
        title: "Export the singing score"
        type: FileDialog.Save
        onAccepted: chantRoot.exportSinging(filePath)
    }
    FileDialog {
        id: gabcDialog
        title: "Import a gabc file"
        type: FileDialog.Load
        onAccepted: chantRoot.importGabc(filePath)
    }

    // measuring boxes: width of a neume code, of a word syllable and of one no-break space,
    // in the same units as the font sizes (the neume lyrics do not seem to widen the spacing
    // themselves, so the word syllable is padded to be at least as wide as its neume)
    TextMetrics { id: mNeume; font.family: previewFontField.text.trim(); font.pixelSize: fontSizeBox.value }
    TextMetrics { id: mWord;  font.family: lyricFontField.text.trim(); font.pixelSize: lyricSizeBox.value }
    TextMetrics { id: mSpace; font.family: lyricFontField.text.trim(); font.pixelSize: lyricSizeBox.value }

    function padFor(neume, word) {
        if (!neume.length || !word.length) return 0;
        mNeume.text = neume; mWord.text = word.replace(/-$/, "");
        mSpace.text = "aa"; var w0 = mSpace.width;
        mSpace.text = "a" + new Array(21).join("\u00A0") + "a";
        var sp1 = (mSpace.width - w0) / 20;
        if (!(sp1 > 0.5)) sp1 = lyricSizeBox.value * 0.25;
        var n = Math.ceil((mNeume.width * padScaleBox.value / 100 - mWord.width) / sp1);
        return n > 0 ? n : 0;
    }

    // follow MuseScore's theme
    SystemPalette { id: sp; colorGroup: SystemPalette.Active }
    property bool darkTheme: (0.299 * sp.window.r + 0.587 * sp.window.g + 0.114 * sp.window.b) < 0.5
    property color shadeBase: darkTheme ? Qt.darker(sp.window, 1.35) : Qt.lighter(sp.window, 1.12)
    property color shadeButton: darkTheme ? Qt.lighter(sp.window, 1.45) : Qt.darker(sp.window, 1.08)
    property color softText: Qt.rgba(sp.windowText.r, sp.windowText.g, sp.windowText.b, 0.5)

    // ------------------------------------------------------------------ helpers
    function log(msg) {
        logArea.text += msg + "\n";
        logArea.cursorPosition = logArea.length;
        console.log(msg);
    }

    function urlToPath(u) {
        var s = u.toString();
        if (!/^file:/i.test(s)) return s;              // already a plain path (the MuseScore file dialog)
        s = s.replace(/^file:\/\/\//, Qt.platform.os === "windows" ? "" : "/");
        return decodeURIComponent(s);
    }

    function famInstalled(name) {
        try { return Qt.fontFamilies().indexOf(name.trim()) >= 0; }
        catch (e) { return true; }
    }

    // pick sensible fonts from the installed ones, unless they are already set
    function detectFonts() {
        var fams = [];
        try { fams = Qt.fontFamilies(); } catch (e) { return; }
        var staffless = "", withStaff = "";
        for (var i = 0; i < fams.length; i++) {
            if (fams[i].indexOf("Caeciliae") < 0) continue;
            if (fams[i].indexOf("Staffless") >= 0) { if (!staffless) staffless = fams[i]; }
            else if (!withStaff) withStaff = fams[i];
        }
        if (!chantFontField.text.length) chantFontField.text = staffless.length ? staffless : "Caeciliae Staffless";
        if (!previewFontField.text.length) previewFontField.text = withStaff.length ? withStaff : "Caeciliae";
        if (!lyricFontField.text.length) {
            var cands = ["Crimson Pro", "Crimson Text", "EB Garamond", "Libertinus Serif", "Cardo"];
            var pick = "Crimson Pro";
            for (var c = 0; c < cands.length; c++)
                if (fams.indexOf(cands[c]) >= 0) { pick = cands[c]; break; }
            lyricFontField.text = pick;
        }
    }

    // ------------------------------------------------------------ syllables
    // A code syllable "sings" when it contains notes. Clefs, bars, signs, accidentals and
    // empty staff never take a word; the words are given out to the sung syllables in order.
    //  - a leading clef gets a note of its own, so the word stays under the first neume
    //  - a syllable that is only a bar or a V/R/A sign is put in front of the next syllable
    //  - a custos (3u) ends a line; the marker syllable  #  makes a custos by itself
    //    (height of the next neume) and ends the line; after a line end the clef is repeated
    //  row.src = index of the code syllable (-1 = none); row.lineEnd = last row of a line;
    //  {br:true} is only a line mark for the preview.
    function stripSigns(c) { return c.replace(/VV|RR|AA/g, ""); }
    function hasNotes(c) { return /[pvnqwsoOPCRLlKkN]/.test(stripSigns(c)); }

    function firstHeightOf(c) {
        var t = stripSigns(c).replace(/^\s*[0-9ZAB][df]/, "");
        var m = t.match(/[0-9ZAB]/);
        return m ? m[0] : "";
    }

    function buildRows(code, words) {
        code = code.replace(/[\r\n]+/g, "");
        words = words.replace(/[\r\n]+/g, " ");
        var cs = code.split("\\");
        var ws = words.split("\\").map(function (w) { return w.trim(); })
                      .filter(function (w) { return w.length > 0; });
        var out = [], wi = 0, pending = "", lastClef = "", needClef = "";
        for (var i = 0; i < cs.length; i++) {
            var c = cs[i];

            // line marker: an automatic custos, then a line end
            if (c.trim() === "#") {
                if (pending.length) { out.push({ neume: pending, word: "", src: i }); pending = ""; }
                var h = "";
                for (var j = i + 1; j < cs.length && !h; j++)
                    if (hasNotes(cs[j])) h = firstHeightOf(cs[j]);
                if (h) out.push({ neume: h + "u", word: "", src: i, lineEnd: true });
                else {
                    for (var q = out.length - 1; q >= 0; q--)
                        if (!out[q].br) { out[q].lineEnd = true; break; }
                }
                out.push({ br: true });
                needClef = lastClef;
                continue;
            }

            // bars and V/R/A signs on their own: in front of the next syllable
            var stripped = stripSigns(c);
            if (/^[\s+;|,'_=\-]*$/.test(stripped) && (/[+;|,]/.test(c) || stripped.length !== c.length)
                    && i < cs.length - 1) {
                pending += c;
                continue;
            }
            if (pending.length) { c = pending + c; pending = ""; }

            // repeat the clef at the start of a new line
            if (needClef.length && repeatClefBox.checked && !/^\s*[0-9ZAB][df]/.test(c))
                out.push({ neume: needClef, word: "", src: -1 });
            needClef = "";
            var mc = c.match(/[0-9ZAB][df]/g);
            if (mc) lastClef = mc[mc.length - 1];

            var m = c.match(/^(\s*[0-9ZAB][df])([\s\S]+)$/);
            if (m && m[2].trim().length) {
                out.push({ neume: m[1], word: "", src: i });
                c = m[2];
            }
            var w = "";
            if (hasNotes(c) && wi < ws.length) w = ws[wi++];
            var ce = /[0-9ZAB]u\s*$/.test(c);
            out.push({ neume: c, word: w, src: i, lineEnd: ce });
            if (ce) { out.push({ br: true }); needClef = lastClef; }
        }
        while (wi < ws.length) out.push({ neume: "", word: ws[wi++], src: -1 });
        return out;
    }

    // rows to insert: no line marks, trailing completely empty rows dropped
    function collectRows() {
        var r = buildRows(codeField.text, lyricsField.text).filter(function (x) { return !x.br; });
        while (r.length && !r[r.length - 1].neume.trim().length && !r[r.length - 1].word.length) r.pop();
        return r;
    }

    function countNonEmpty(s) {
        var parts = s.split("\\"), n = parts.length;
        while (n > 0 && !parts[n - 1].trim().length) n--;
        return n;
    }

    // "Ky-ri-e e-lé-i-son" -> "Ky-\ri-\e\e-\lé-\i-\son"
    function autoSplitWords() {
        var toks = lyricsField.text.replace(/\\/g, " ").trim().split(/\s+/);
        var out = [];
        for (var i = 0; i < toks.length; i++) {
            if (!toks[i].length) continue;
            var parts = toks[i].split("-");
            for (var k = 0; k < parts.length; k++) {
                if (!parts[k].length) continue;
                out.push(parts[k] + (k < parts.length - 1 ? "-" : ""));
            }
        }
        lyricsField.text = out.join("\\");
        saveCfg();
    }

    // -------------------------------------------------------------- palette
    function rankOf(c) {
        if (c >= "0" && c <= "9") return parseInt(c);
        if (c === "A") return -1;
        if (c === "B") return -2;
        if (c === "Z") return 10;
        return null;
    }

    // the two heights in the order the glyph needs
    function pairString(order) {
        var a = h1Char, b = h2Char;
        var ra = rankOf(a), rb = rankOf(b);
        if (order === "any" || ra === null || rb === null) return a + b;
        var lowFirst = (order === "asc");
        var aIsLower = (ra <= rb);
        return (lowFirst === aIsLower) ? a + b : b + a;
    }

    function codeFor(kind, e) {
        if (e.tpl !== undefined) {
            var ra = rankOf(h1Char), rb = rankOf(h2Char);
            var hi = (ra !== null && rb !== null && ra < rb) ? h2Char : h1Char;
            var lo = (hi === h1Char) ? h2Char : h1Char;
            if (ra === rb) { hi = h1Char; lo = h2Char; }
            return e.tpl.replace("{hi}", hi).replace("{lo}", lo);
        }
        if (kind === "single") return h1Char + e.c;
        if (kind === "pair") return pairString(e.order) + e.c;
        if (kind === "mark") return (markHeightBox.checked ? h2Char : "") + e.c;
        return e.c;
    }

    function sampleFor(kind, e) {
        if (e.g !== undefined) return e.g;
        if (kind === "single") return "3" + e.c;
        return e.c;
    }

    function insertCode(code) {
        var p = codeField.cursorPosition;
        codeField.insert(p, code);
        codeField.cursorPosition = p + code.length;
        codeField.forceActiveFocus();
        saveCfg();
    }

    function pickHeight(ch) {
        if (pickTarget === 1) h1Char = ch; else h2Char = ch;
        saveCfg();
    }

    // ------------------------------------------------------------- persistence
    function cfgPath() { return urlToPath(Qt.resolvedUrl("caeciliae-chant-ms4.json")); }

    function loadCfg() {
        try {
            cfg.source = cfgPath();
            if (!cfg.exists()) return;
            var o = JSON.parse(cfg.read());
            chantFontField.text = o.chantFont || "";
            previewFontField.text = o.previewFont || "";
            lyricFontField.text = o.lyricFont || "";
            if (o.fontSize) fontSizeBox.value = o.fontSize;
            if (o.previewSize) previewSizeBox.value = o.previewSize;
            if (o.lyricSize) lyricSizeBox.value = o.lyricSize;
            if (o.offset !== undefined) offsetField.text = "" + o.offset;
            if (o.wordOffset !== undefined) wordOffsetField.text = "" + o.wordOffset;
            if (o.gabcBreak !== undefined) gabcBreakBox.currentIndex = o.gabcBreak;
            if (o.gabcMin !== undefined) gabcMinBox.value = o.gabcMin;
            if (o.gabcMax !== undefined) gabcMaxBox.value = o.gabcMax;
            if (o.lineLen2 !== undefined) lineLenBox.value = o.lineLen2;
            if (o.singLow !== undefined) singLowBox.currentIndex = o.singLow;
            if (o.singTempo !== undefined) singTempoBox.value = o.singTempo;
            if (o.colourCodes !== undefined) colourBox.checked = o.colourCodes;
            if (o.wordGap !== undefined) wordGapBox.value = o.wordGap;
            if (o.padScale !== undefined) padScaleBox.value = o.padScale;
            if (o.breakLines !== undefined) breakBox.checked = o.breakLines;
            if (o.repeatClef !== undefined) repeatClefBox.checked = o.repeatClef;
                        if (o.shortCustos !== undefined) shortCustosBox.checked = o.shortCustos;
            if (o.h1) h1Char = o.h1;
            if (o.h2) h2Char = o.h2;
            if (o.code !== undefined) codeField.text = o.code;
            if (o.lyrics !== undefined) lyricsField.text = o.lyrics;
            if (o.title !== undefined) titleField.text = o.title;
            if (o.melody !== undefined) melody = o.melody;
        } catch (e) { console.log("loadCfg: " + e); }
    }

    function saveCfg() {
        try {
            cfg.source = cfgPath();
            cfg.write(JSON.stringify({
                chantFont: chantFontField.text, previewFont: previewFontField.text,
                lyricFont: lyricFontField.text,
                fontSize: fontSizeBox.value, previewSize: previewSizeBox.value,
                lyricSize: lyricSizeBox.value,
                wordGap: wordGapBox.value, padScale: padScaleBox.value, breakLines: breakBox.checked, repeatClef: repeatClefBox.checked, shortCustos: shortCustosBox.checked, offset: offsetField.text, wordOffset: wordOffsetField.text, gabcBreak: gabcBreakBox.currentIndex, gabcMin: gabcMinBox.value, gabcMax: gabcMaxBox.value, lineLen2: lineLenBox.value, singLow: singLowBox.currentIndex, singTempo: singTempoBox.value, colourCodes: colourBox.checked,
                h1: h1Char, h2: h2Char,
                code: codeField.text, lyrics: lyricsField.text, title: titleField.text, melody: melody
            }));
        } catch (e) { console.log("saveCfg: " + e); }
    }

    Timer { id: saveTimer; interval: 700; onTriggered: saveCfg() }

    Component.onCompleted: {
        loadCfg();
        detectFonts();
    }

    // ------------------------------------------------------------ score output
    // "single", "begin", "middle", "end" or "" for every row (a trailing "-" continues the word)
    function syllabics(list) {
        var res = [], prevJoined = false;
        for (var i = 0; i < list.length; i++) {
            var t = list[i].word;
            if (!t.length) { res.push(""); continue; }
            var joined = /-$/.test(t);
            var s;
            if (!prevJoined && !joined) s = "single";
            else if (!prevJoined && joined) s = "begin";
            else if (prevJoined && joined) s = "middle";
            else s = "end";
            res.push(s);
            prevJoined = joined;
        }
        return res;
    }

    function syllabicEnum(s) {
        if (s === "begin") return Lyrics.BEGIN;
        if (s === "middle") return Lyrics.MIDDLE;
        if (s === "end") return Lyrics.END;
        return Lyrics.SINGLE;
    }

    function parseOffset() {
        var v = parseFloat(offsetField.text.replace(",", "."));
        return isNaN(v) ? 0 : v;
    }

    function parseWordOffset() {
        var v = parseFloat(wordOffsetField.text.replace(",", "."));
        return isNaN(v) ? 0 : v;
    }

    // word syllables: verse 1 (anything that is not a Caeciliae neume line)
    function isWordLyric(l) {
        try { return l.verse === 1 && ("" + l.fontFace).indexOf("Caeciliae") < 0; }
        catch (e) { return false; }
    }

    function placeWordLyric(l, off) {
        try { l.offsetY = off; } catch (e2) { log("word offsetY: " + e2); }
    }

    function isNeumeLyric(l) {
        try { return l.verse === 0 && ("" + l.fontFace).indexOf("Caeciliae") >= 0; }
        catch (e) { return false; }
    }

    function placeNeumeLyric(l, off) {
        try { l.autoplace = false; } catch (e1) { log("autoplace: " + e1); }
        try { l.offsetY = off; } catch (e2) { log("offsetY: " + e2); }
    }

    // ------------------------------------------------------------ score output
    function lineSplit(list) {
        var lines = [], cur = [];
        for (var i = 0; i < list.length; i++) {
            cur.push(list[i]);
            if (list[i].lineEnd) { lines.push(cur); cur = []; }
        }
        if (cur.length) lines.push(cur);
        return lines;
    }

    // true / false, or null when the measure's elements cannot be read
    function hasLayoutBreak(m) {
        try {
            var els = m.elements;
            for (var i = 0; i < els.length; i++)
                if (els[i].type === Element.LAYOUT_BREAK) return true;
            return false;
        } catch (e) { return null; }
    }

    function hideTimeSigAt(t) {
        try {
            var c = curScore.newCursor();
            c.rewindToTick(t);
            var seg = c.measure.firstSegment;
            while (seg) {
                if (seg.segmentType === Segment.TimeSig) {
                    try { seg.elementAt(0).visible = false; } catch (e1) { }
                }
                seg = seg.next;
            }
        } catch (e) { log("(time signature not hidden: " + e + ")"); }
    }

    // pass 2: hide the notes and stems, add the lyrics (and the system breaks)
    // breakIdx[j] true = a system break after row j. Returns the ticks where a break failed.
    function decorate(list, startTick, breakIdx) {
        var face = chantFontField.text.trim();
        var size = fontSizeBox.value;
        var lface = lyricFontField.text.trim();
        var lsize = lyricSizeBox.value;
        var off = parseOffset();
        var woff = parseWordOffset();
        var n = list.length;
        var failed = [];
        var breaks = 0;

        curScore.startCmd();
        try {
            var c2 = curScore.newCursor();
            c2.rewindToTick(startTick);
            var done = 0;
            for (var j = 0; j < n; j++) {
                var el = c2.element;
                if (!el) { log("Ran out of score at syllable " + (j + 1) + "."); break; }
                try { if (el.notes && el.notes.length) el.notes[0].visible = false; } catch (e3) { log("note hide: " + e3); }
                try { if (el.stem) el.stem.visible = false; } catch (e4) { log("stem hide: " + e4); }
                try { if (el.hook) el.hook.visible = false; } catch (e4b) { }

                if (list[j].neume.length) {
                    var l1 = newElement(Element.LYRICS);
                    l1.text = list[j].neume;
                    l1.verse = 0;
                    l1.fontFace = face;
                    l1.fontSize = size;
                    try { l1.autoplace = false; } catch (e6) { }
                    c2.add(l1);
                }
                if (list[j].word.length) {
                    var l2 = newElement(Element.LYRICS);
                    l2.text = list[j].word + (/-$/.test(list[j].word) ? "" : gapStr)
                              + new Array(padFor(list[j].neume, list[j].word) + 1).join(" ");
                    l2.verse = 1;
                    if (lface.length) l2.fontFace = lface;
                    l2.fontSize = lsize;
                    try { l2.syllabic = Lyrics.SINGLE; } catch (e5) { log("syllabic: " + e5); }
                    c2.add(l2);
                }

                // set the offsets on the lyrics as they are in the chord now
                var ch = c2.element;
                if (ch && ch.lyrics) {
                    for (var k = 0; k < ch.lyrics.length; k++) {
                        if (isWordLyric(ch.lyrics[k])) placeWordLyric(ch.lyrics[k], woff);
                        if (isNeumeLyric(ch.lyrics[k])) {
                            placeNeumeLyric(ch.lyrics[k], off);
                            if (j === 0) log("First neume lyric: font '" + ch.lyrics[k].fontFace + "' size "
                                             + ch.lyrics[k].fontSize + ", offsetY read back = " + ch.lyrics[k].offsetY
                                             + ", autoplace = " + ch.lyrics[k].autoplace);
                        }
                    }
                }

                if (breakIdx && breakIdx[j]) {
                    var mm = c2.measure, tk = c2.tick;
                    try {
                        var lb = newElement(Element.LAYOUT_BREAK);
                        try { lb.layoutBreakType = (typeof LayoutBreak !== "undefined") ? LayoutBreak.LINE : 0; }
                        catch (eb) { lb.layoutBreakType = 0; }
                        c2.add(lb);
                    } catch (eb2) { log("Line break element: " + eb2); }
                    if (hasLayoutBreak(mm) === false) failed.push(tk); else breaks++;
                }
                c2.next();
                done++;
            }
            log("Inserted " + done + " syllable(s) at tick " + startTick + (breaks ? ", " + breaks + " system break(s)." : "."));
        } catch (e7) {
            log("Error (lyrics): " + e7);
        }
        curScore.endCmd();
        return failed;
    }

    // chant as it comes: quarter notes in the existing measures, MuseScore wraps the lines
    function insertFlat(list) {
        var n = list.length;
        var startTick = 0;

        curScore.startCmd();
        try {
            var cursor = curScore.newCursor();
            cursor.rewind(1);                         // start of the selection ...
            if (!cursor.segment) cursor.rewind(0);    // ... or of the score
            startTick = cursor.tick;

            var beats = 4, avail = 0;
            try {
                var ts = cursor.measure.timesigActual;
                beats = ts.numerator * 4 / ts.denominator;
            } catch (e1) { log("(time signature not read, assuming 4/4)"); }
            try {
                var m = cursor.measure;
                while (m) { avail++; m = m.nextMeasure; }
            } catch (e2) { log("(measures not counted)"); }
            var need = Math.ceil(n / Math.max(1, beats)) + 1 - avail;
            if (need > 0) {
                log("Appending " + need + " measure(s).");
                curScore.appendMeasures(need);
                cursor = curScore.newCursor();
                cursor.rewindToTick(startTick);
            }

            cursor.setDuration(1, 4);
            for (var i = 0; i < n; i++) cursor.addNote(67);
        } catch (e) {
            log("Error (notes): " + e);
        }
        curScore.endCmd();

        decorate(list, startTick, null);
    }

    // chant with line ends: every line becomes one measure (n/4 time signature, hidden)
    // that ends with a system break
    function insertLines(list) {
        var lines = lineSplit(list);
        var n = list.length;
        var maxLen = 0;
        for (var i = 0; i < lines.length; i++) maxLen = Math.max(maxLen, lines[i].length);

        // start of the measure at the selection or at the score start
        var startTick = 0;
        try {
            var c = curScore.newCursor();
            c.rewind(1);
            if (!c.segment) c.rewind(0);
            try { startTick = c.measure.firstSegment.tick; } catch (e0) { startTick = c.tick; }
        } catch (e1) { log("Start: " + e1); }

        // enough empty room (quarters), with a margin for the re-barring
        var needQ = n + 2 * maxLen + 8, haveQ = 0;
        try { haveQ = (curScore.lastSegment.tick - startTick) / 480; } catch (e2) { haveQ = 0; }
        if (haveQ < needQ) {
            var add = Math.ceil((needQ - haveQ) / 4);
            log("Appending " + add + " measure(s).");
            curScore.startCmd();
            try { curScore.appendMeasures(add); } catch (e3) { log("appendMeasures: " + e3); }
            curScore.endCmd();
        }

        // a line that ends with a custos: the custos gets a short note (a 16th), so that
        // the justified line does not leave a stretched gap behind it
        var shortEnd = [], lineTicks = [];
        for (var k0 = 0; k0 < lines.length; k0++) {
            var ln0 = lines[k0], last0 = ln0[ln0.length - 1];
            var sc = shortCustosBox.checked && ln0.length > 1 && ln0.length <= 24
                     && /^\s*[0-9ZAB]u\s*$/.test(last0.neume);
            shortEnd.push(sc);
            lineTicks.push(sc ? (ln0.length - 1) * 480 + 120 : ln0.length * 480);
        }

        // one time signature per line
        var t = startTick, ok = true;
        for (var k = 0; k < lines.length && ok; k++) {
            var L = lines[k].length;
            curScore.startCmd();
            try {
                var cc = curScore.newCursor();
                cc.rewindToTick(t);
                var tsig = newElement(Element.TIMESIG);
                tsig.timesig = shortEnd[k] ? fraction((L - 1) * 4 + 1, 16) : fraction(L, 4);
                try { tsig.showCourtesySig = false; } catch (e4) { }
                cc.add(tsig);
                hideTimeSigAt(t);
            } catch (e5) { log("Time signature: " + e5); ok = false; }
            curScore.endCmd();
            t += lineTicks[k];
        }
        if (!ok) {
            log("Line measures failed; inserting without system breaks.");
            insertFlat(list);
            return;
        }

        // the notes
        curScore.startCmd();
        try {
            var cn = curScore.newCursor();
            cn.rewindToTick(startTick);
            for (var k3 = 0; k3 < lines.length; k3++) {
                for (var r3 = 0; r3 < lines[k3].length; r3++) {
                    if (shortEnd[k3] && r3 === lines[k3].length - 1) cn.setDuration(1, 16);
                    else cn.setDuration(1, 4);
                    cn.addNote(67);
                }
            }
        } catch (e6) { log("Error (notes): " + e6); }
        curScore.endCmd();

        // lyrics, and a system break after every line but the last
        var breakIdx = [], pos = 0;
        for (var k2 = 0; k2 < lines.length; k2++) {
            pos += lines[k2].length;
            if (k2 < lines.length - 1) breakIdx[pos - 1] = true;
        }
        var failed = decorate(list, startTick, breakIdx);

        // fallback: the "system break" command on a selection
        for (var f = 0; f < failed.length; f++) {
            try {
                curScore.selection.selectRange(failed[f], failed[f] + 1, 0, 1);
                cmd("system-break");
            } catch (e7) { log("system-break command: " + e7); }
        }
        if (failed.length) log(failed.length + " system break(s) added with the command instead.");
    }

    // put the title in the score: the score properties, and the title text of the first frame
    function applyTitle() {
        var t = titleField.text.trim();
        if (!t.length || typeof curScore === "undefined" || !curScore) return;
        if (titleMetaBox.checked) {
            try { curScore.startCmd(); curScore.setMetaTag("workTitle", t); curScore.endCmd(); log("Title (properties): " + t); }
            catch (e) { log("Title properties: " + e); }
        }
        if (titleFrameBox.checked) setTitleText(t);
    }
    function setTitleText(t) {
        var frame = null, titleEl = null, readable = false;
        try {
            var sys = curScore.systems;
            if (sys && sys.length > 0) {
                frame = sys[0].first;
                readable = true;
                var els = frame && frame.elements ? frame.elements : [];
                for (var i = 0; i < els.length && !titleEl; i++) {
                    var el = els[i];
                    if (el.type !== Element.TEXT) continue;
                    var isTitle = false;
                    try { isTitle = (el.subStyle === Tid.TITLE); } catch (e1) { }
                    if (isTitle) titleEl = el;
                }
            }
        } catch (e2) { log("Title frame: " + e2); }
        if (titleEl) {
            try {
                curScore.startCmd();
                titleEl.text = t;
                curScore.endCmd();
                if (("" + titleEl.text).indexOf(t) >= 0) { log("Title text replaced."); return; }
            } catch (e3) { log("Title text: " + e3); }
            // could not change it: remove the frame and add a new title
            try {
                curScore.startCmd();
                curScore.removeElement(frame);
                curScore.endCmd();
                curScore.startCmd();
                curScore.addText("title", t);
                curScore.endCmd();
                log("Title frame replaced.");
            } catch (e4) { log("Title frame: " + e4 + " (edit the title text by hand)"); }
            return;
        }
        if (readable) {
            try { curScore.startCmd(); curScore.addText("title", t); curScore.endCmd(); log("Title text added."); }
            catch (e5) { log("Title text: " + e5); }
        } else log("The title text could not be found; edit it by hand.");
    }

    // the text of an input box with the \ in blue and the custos in red (rich text for the overlay)
    function colourised(t, isCode) {
        function esc(s) { return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/ /g, "&nbsp;"); }
        var parts = t.replace(/[\r\n]+/g, "").split("\\"), r = [];
        for (var i = 0; i < parts.length; i++) {
            var s = esc(parts[i]);
            if (isCode && (/^\s*[0-9ZAB]u\s*$/.test(parts[i]) || /^\s*#\s*$/.test(parts[i]))) s = '<font color="#dc2626">' + s + '</font>';
            r.push(s);
        }
        return r.join('<font color="#2563eb">\\</font>');
    }
    Component {
        id: caretComp
        Rectangle { width: 2; color: sp.windowText }
    }

    // click on a syllable in the preview: select its code in the code line
    function selectSyllable(idx) {
        if (idx < 0) return;
        var cs = codeField.text.replace(/[\r\n]+/g, "").split("\\");
        if (idx >= cs.length) return;
        var start = 0;
        for (var j = 0; j < idx; j++) start += cs[j].length + 1;
        codeField.forceActiveFocus();
        codeField.select(start, start + cs[idx].length);
    }

    function insertChant() {
        logArea.text = "";
        saveCfg();
        var list = collectRows();
        if (list.length === 0) { log("Nothing to insert."); return; }
        if (typeof curScore === "undefined" || !curScore) { log("Open a score first."); return; }
        var anyEnd = false;
        for (var i = 0; i < list.length; i++) if (list[i].lineEnd) anyEnd = true;
        if (breakBox.checked && anyEnd) insertLines(list); else insertFlat(list);
        applyTitle();
    }

    // set the vertical offset of the neume lyrics: in the selected range, on the
    // selected lyrics, or (nothing selected) everywhere in the score
    function applyOffset(kind) {
        var words = (kind === "word");
        logArea.text = "";
        saveCfg();
        if (typeof curScore === "undefined" || !curScore) { log("Open a score first."); return; }
        var off = words ? parseWordOffset() : parseOffset();
        var count = 0, lastRead = null;
        curScore.startCmd();
        try {
            var sel = curScore.selection;
            var range = false, startTick = 0, endTick = -1, picked = [];
            if (sel) {
                if (sel.isRange) {
                    range = true;
                    startTick = sel.startSegment ? sel.startSegment.tick : 0;
                    endTick = sel.endSegment ? sel.endSegment.tick : -1;
                } else if (sel.elements && sel.elements.length) {
                    for (var q = 0; q < sel.elements.length; q++)
                        if (sel.elements[q].type === Element.LYRICS && (words ? isWordLyric(sel.elements[q]) : isNeumeLyric(sel.elements[q])))
                            picked.push(sel.elements[q]);
                }
            }
            if (picked.length) {
                for (var p = 0; p < picked.length; p++) {
                    if (words) placeWordLyric(picked[p], off); else placeNeumeLyric(picked[p], off);
                    lastRead = picked[p].offsetY; count++;
                }
            } else {
                for (var s = 0; s < curScore.nstaves; s++) {
                    var cursor = curScore.newCursor();
                    cursor.staffIdx = s;
                    cursor.voice = 0;
                    cursor.rewindToTick(range ? startTick : 0);
                    while (cursor.segment && (endTick < 0 || cursor.tick < endTick)) {
                        var el = cursor.element;
                        if (el && el.type === Element.CHORD && el.lyrics) {
                            for (var k = 0; k < el.lyrics.length; k++) {
                                if (words ? isWordLyric(el.lyrics[k]) : isNeumeLyric(el.lyrics[k])) {
                                    if (words) placeWordLyric(el.lyrics[k], off); else placeNeumeLyric(el.lyrics[k], off);
                                    lastRead = el.lyrics[k].offsetY;
                                    count++;
                                }
                            }
                        }
                        cursor.next();
                    }
                }
            }
        } catch (e) { log("Error: " + e); }
        curScore.endCmd();
        log((words ? "Word" : "Neume") + " offset " + off + " applied to " + count + " lyric(s)."
            + (lastRead !== null ? " Read back: " + lastRead : ""));
    }

    // style values that put the first neume at the very start of every staff
    property var flushStyle: [
        ["systemHeaderDistance", 0], ["systemHeaderTimeSigDistance", 0],
        ["systemHeaderMinStartOfSystemDistance", 0], ["barNoteDistance", 0], ["noteBarDistance", 0],
        ["clefLeftMargin", 0], ["keysigLeftMargin", 0], ["timesigLeftMargin", 0]
    ]

    function flushStart() {
        logArea.text = "";
        if (typeof curScore === "undefined" || !curScore) { log("Open a score first."); return; }
        var ok = 0;
        curScore.startCmd();
        for (var i = 0; i < flushStyle.length; i++) {
            try {
                curScore.style.setValue(flushStyle[i][0], flushStyle[i][1]);
                ok++;
            } catch (e) { log(flushStyle[i][0] + ": " + e); }
        }
        curScore.endCmd();
        log("Staff start set flush: " + ok + " of " + flushStyle.length + " style values changed.");
    }

    function nudge(d) {
        offsetField.text = (Math.round((parseOffset() + d) * 100) / 100).toString();
        applyOffset("neume");
    }

    function nudgeWords(d) {
        wordOffsetField.text = (Math.round((parseWordOffset() + d) * 100) / 100).toString();
        applyOffset("word");
    }

    function showHelp() {
        logArea.text = "";
        log("Dialog size seen by the plugin: " + Math.round(mainPane.width) + " x " + Math.round(mainPane.height) + " (requested " + chantRoot.width + " x " + chantRoot.height + ")");
        log("Code line: neume codes, with \\ between syllables. Words line: one word syllable per \\ part, in the same order.");
        log("End a word syllable with - when the word continues (Ky-\\ri-\\e). 'Auto-split' turns 'Ky-ri-e e-lé-i-son' into that form.");
        log("Click a height on the mini staff (blue = height 1, orange = height 2; choose which one with the radio buttons), then press a glyph button.");
        log("You can also insert at the default height and edit the digits in the code line.");
        log("Heights: 1, 3, 5, 7 are the four lines from the bottom up; 2, 4, 6 are the spaces. Z above 9; B and A below 0.");
        log("Empty staff: _ = - ' are four widths. A space is a gap without staff lines. The code is kept exactly as typed.");
        log("Insertion starts at the selection (or the start of the score) and replaces what is there.");
        log("Lines: a custos (3u) ends a line. The syllable  #  (as in 5p\\#\\3p) makes the custos itself, from the height of the next neume. Every line becomes one measure with a system break, and the clef is repeated (Settings).");
        log("Bars and V/R/A signs typed as a syllable of their own are put in front of the next syllable. Save text / Load text keep your two lines in a .txt file.");
        log("Import gabc…: converts a .gabc file (GregoBase etc.) into the two lines. Line breaks come from gabc z marks and/or bars (Settings). Check the preview afterwards.");
        log("Offset: negative = up. The arrows move the neumes by 0.25 staff space and act on the selection (range or lyrics), or on the whole score.");
    }

    // -------------------------------------------------------------------- UI
    Pane {
        id: mainPane
        anchors.fill: parent
        padding: 0
        background: Rectangle { color: sp.window }
        palette.window: sp.window
        palette.windowText: sp.windowText
        palette.text: sp.windowText
        palette.base: shadeBase
        palette.button: shadeButton
        palette.buttonText: sp.windowText
        palette.highlight: "#3b82f6"
        palette.highlightedText: "#ffffff"
        palette.placeholderText: softText
        palette.mid: softText
        palette.dark: softText
        palette.toolTipBase: shadeBase
        palette.toolTipText: sp.windowText

        RowLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 14

            // ================================================== left: editor
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 820
                Layout.minimumWidth: 0
                clip: true
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Button { text: chantRoot.settingsOpen ? "Settings ▴" : "Settings ▾"; focusPolicy: Qt.NoFocus
                        onClicked: chantRoot.settingsOpen = !chantRoot.settingsOpen
                        ToolTip.visible: hovered; ToolTip.text: "Fonts, sizes and line options" }
                    Button { text: "Save text…"; focusPolicy: Qt.NoFocus; onClicked: openDialog(saveDialog)
                        ToolTip.visible: hovered; ToolTip.text: "Save the neume codes and the words to a text file" }
                    Button { text: "Load text…"; focusPolicy: Qt.NoFocus; onClicked: openDialog(loadDialog)
                        ToolTip.visible: hovered; ToolTip.text: "Load neume codes and words from a text file saved here" }
                    Button { text: "Import gabc…"; focusPolicy: Qt.NoFocus; onClicked: openDialog(gabcDialog)
                        ToolTip.visible: hovered; ToolTip.text: "Convert a gabc file (e.g. from GregoBase) to neume codes and words" }
                    Button { text: "Singing score…"; focusPolicy: Qt.NoFocus; onClicked: openDialog(xmlDialog)
                        ToolTip.visible: hovered; ToolTip.text: "Write the melody (from the gabc import) to a MusicXML file with the words, to sing or play in MuseScore. It does not touch this score." }
                    Item { Layout.fillWidth: true }
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: chantRoot.settingsOpen
                    spacing: 14
                    CheckBox { id: breakBox; text: "Break lines at custos"; checked: true; focusPolicy: Qt.NoFocus
                        onToggled: saveCfg()
                        ToolTip.visible: hovered
                        ToolTip.text: "A custos (3u) or the # marker ends a line: every line becomes one measure followed by a system break" }
                    CheckBox { id: repeatClefBox; text: "Repeat the clef after a line"; checked: true; focusPolicy: Qt.NoFocus
                        onToggled: saveCfg()
                        ToolTip.visible: hovered
                        ToolTip.text: "Start every new line with the last clef used (unless the line starts with a clef already)" }
                    CheckBox { id: shortCustosBox; text: "Short custos note"; checked: true; focusPolicy: Qt.NoFocus
                        onToggled: saveCfg()
                        ToolTip.visible: hovered
                        ToolTip.text: "Give the custos a very short note so it sits at the end of the line instead of one gap before it" }
                    CheckBox { id: colourBox; text: "Colour \\ and custos (experimental)"; checked: false; focusPolicy: Qt.NoFocus
                        onToggled: saveCfg()
                        ToolTip.visible: hovered
                        ToolTip.text: "Show the syllable separators in blue and custos in red in the input boxes. If the text looks doubled or shifted, switch it off." }
                    Item { Layout.fillWidth: true }
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: chantRoot.settingsOpen
                    spacing: 8
                    Label { text: "Title" }
                    TextField { id: titleField; Layout.fillWidth: true; placeholderText: "filled from the gabc name; empty = leave the score title alone" }
                    CheckBox { id: titleMetaBox; text: "score properties"; checked: true; focusPolicy: Qt.NoFocus
                        ToolTip.visible: hovered; ToolTip.text: "Set the score's title (File > Project properties) when inserting" }
                    CheckBox { id: titleFrameBox; text: "title text"; checked: true; focusPolicy: Qt.NoFocus
                        ToolTip.visible: hovered; ToolTip.text: "Replace the title text above the first system (a title text is added if there is none)" }
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: chantRoot.settingsOpen
                    spacing: 8
                    Label { text: "Line breaks" }
                    ComboBox { id: gabcBreakBox; model: ["by line length", "z marks only", "full bars", "half and full bars", "every bar"]; currentIndex: 0; focusPolicy: Qt.NoFocus
                        implicitWidth: 170
                        ToolTip.visible: hovered; ToolTip.text: "Where a gabc import starts a new line" }
                    Label { text: "Line length %" }
                    SpinBox { id: lineLenBox; from: 20; to: 400; stepSize: 10; value: 100; editable: true; onValueModified: saveCfg()
                        ToolTip.visible: hovered; ToolTip.text: "100 = normal. Lower = fewer neumes per line, higher = more. Lines end at a bar when possible, otherwise at a word end." }
                    Button { text: "Re-flow lines"; onClicked: reflowLines()
                        ToolTip.visible: hovered; ToolTip.text: "Replace the line breaks (#) in the code line by new ones, using the line length. A typed custos stays a fixed line end." }
                    Label { text: "min"; visible: gabcBreakBox.currentIndex >= 2 }
                    SpinBox { id: gabcMinBox; from: 1; to: 60; value: 6; editable: true; visible: gabcBreakBox.currentIndex >= 2 }
                    Label { text: "max"; visible: gabcBreakBox.currentIndex >= 2 }
                    SpinBox { id: gabcMaxBox; from: 0; to: 80; value: 0; editable: true; visible: gabcBreakBox.currentIndex >= 2
                        ToolTip.visible: hovered; ToolTip.text: "Syllables per line (bar modes): minimum before a bar may end the line; maximum 0 = none" }
                    Item { Layout.fillWidth: true }
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: chantRoot.settingsOpen
                    spacing: 8
                    Label { text: "Singing score: Do is" }
                    ComboBox { id: singLowBox; model: ["C4 (written, women)", "C3 (an octave lower, men)"]; currentIndex: 0; focusPolicy: Qt.NoFocus
                        implicitWidth: 200; onActivated: saveCfg() }
                    Label { text: "tempo (quarter = one note pair)" }
                    SpinBox { id: singTempoBox; from: 30; to: 200; value: 90; editable: true; onValueModified: saveCfg() }
                    Item { Layout.fillWidth: true }
                }

                GridLayout {
                    Layout.fillWidth: true
                    visible: chantRoot.settingsOpen
                    columns: 5
                    columnSpacing: 8
                    rowSpacing: 3

                    Label { text: "Chant font" }
                    TextField { id: chantFontField; Layout.fillWidth: true; onEditingFinished: saveCfg() }
                    Label {
                        text: famInstalled(chantFontField.text) ? "installed" : "NOT FOUND"
                        font.bold: !famInstalled(chantFontField.text)
                        color: famInstalled(chantFontField.text) ? softText : "#e05050"
                    }
                    Label { text: "Size (pt)" }
                    SpinBox { id: fontSizeBox; from: 6; to: 96; value: 25; editable: true; onValueModified: saveCfg() }

                    Label { text: "Lyrics font" }
                    TextField { id: lyricFontField; Layout.fillWidth: true; onEditingFinished: saveCfg() }
                    Label {
                        text: famInstalled(lyricFontField.text) ? "installed" : "NOT FOUND"
                        font.bold: !famInstalled(lyricFontField.text)
                        color: famInstalled(lyricFontField.text) ? softText : "#e05050"
                    }
                    Label { text: "Size (pt)" }
                    SpinBox { id: lyricSizeBox; from: 6; to: 48; value: 11; editable: true; onValueModified: saveCfg() }

                    Label { text: "Preview font" }
                    TextField { id: previewFontField; Layout.fillWidth: true; onEditingFinished: saveCfg() }
                    Label {
                        text: famInstalled(previewFontField.text) ? "installed" : "NOT FOUND"
                        font.bold: !famInstalled(previewFontField.text)
                        color: famInstalled(previewFontField.text) ? softText : "#e05050"
                    }
                    Label { text: "Preview px" }
                    SpinBox { id: previewSizeBox; from: 12; to: 120; value: 40; editable: true; onValueModified: saveCfg() }
                }

                // ---------------------------------------------------- code line
                RowLayout {
                    Layout.fillWidth: true
                    Label { text: "Neume codes"; font.bold: true }
                    Label { text: "(\\ separates syllables; clefs and bars take no word)"; color: softText }
                    Item { Layout.fillWidth: true }
                    Label {
                        property int nc: codeField.text.split("\\").filter(function (c) { return chantRoot.hasNotes(c); }).length
                        property int nw: lyricsField.text.split("\\").filter(function (w) { return w.trim().length > 0; }).length
                        text: nc + " sung code syllable(s), " + nw + " word syllable(s)"
                        color: (nc !== nw && nw > 0) ? "#e0a030" : softText
                    }
                }
                ScrollView {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 80
                    clip: true
                    TextArea {
                        id: codeField
                        font.family: "monospace"
                        font.pixelSize: 15
                        wrapMode: TextEdit.WrapAnywhere
                        selectByMouse: true
                        color: colourBox.checked ? "transparent" : palette.text
                        selectionColor: colourBox.checked ? "#663b82f6" : palette.highlight
                        selectedTextColor: colourBox.checked ? "transparent" : palette.highlightedText
                        cursorDelegate: colourBox.checked ? caretComp : null
                        background: Rectangle {
                            color: codeField.palette.base
                            border.width: codeField.activeFocus ? 2 : 1
                            border.color: codeField.activeFocus ? codeField.palette.highlight : codeField.palette.mid
                            Text {
                                visible: colourBox.checked
                                x: codeField.leftPadding; y: codeField.topPadding
                                width: codeField.width - codeField.leftPadding - codeField.rightPadding
                                font: codeField.font
                                wrapMode: Text.WrapAnywhere
                                textFormat: Text.StyledText
                                color: sp.windowText
                                text: chantRoot.colourised(codeField.text, true)
                            }
                        }
                        placeholderText: "e.g.   7d\\1p\\2p\\45P\\54C"
                        onTextChanged: saveTimer.restart()
                        Keys.onPressed: function (event) {
                            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) event.accepted = true;
                        }
                    }
                }

                // ----------------------------------------------------- preview
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 120
                    color: "#fbf8ef"
                    border.color: "#c9c2b0"

                    ScrollView {
                        id: pv
                        anchors.fill: parent
                        anchors.margins: 6
                        contentWidth: availableWidth
                        clip: true

                        Flow {
                            width: pv.availableWidth
                            spacing: 0

                            Repeater {
                                model: chantRoot.rows
                                delegate: Item {
                                    id: col
                                    property bool isBr: modelData.br === true
                                    property string nm: modelData.neume !== undefined ? modelData.neume : ""
                                    property string wd: modelData.word !== undefined ? modelData.word : ""
                                    TextMetrics { id: tmN; font.family: chantRoot.previewFont; font.pixelSize: chantRoot.previewSize
                                                  text: joinBox.checked ? col.nm + "=" : col.nm }
                                    TextMetrics { id: tmS; font.family: chantRoot.previewFont; font.pixelSize: chantRoot.previewSize; text: "/" }
                                    TextMetrics { id: tmW; font.family: chantRoot.lyricFont; font.pixelSize: 17; text: (col.wd.length === 0 || /-$/.test(col.wd)) ? col.wd : col.wd + chantRoot.gapStr }
                                    property real colW: Math.max(tmN.width, tmW.width) + (joinBox.checked ? 6 : 12)
                                    property int fill: joinBox.checked ? Math.max(0, Math.ceil((colW - tmN.width) / Math.max(1, tmS.width))) : 0
                                    width: isBr ? pv.availableWidth : colW
                                    height: isBr ? 1 : neumeText.implicitHeight + wordText.implicitHeight + 8

                                    Rectangle {
                                        anchors.fill: parent
                                        visible: !col.isBr
                                        color: "#3b82f6"
                                        opacity: modelData.src === chantRoot.curSyl ? 0.14 : 0
                                    }
                                    Text {
                                        id: neumeText
                                        visible: !col.isBr
                                        x: 0; y: 0
                                        font.family: chantRoot.previewFont
                                        font.pixelSize: chantRoot.previewSize
                                        color: "#1a1a1a"
                                        text: joinBox.checked ? col.nm + "=" + new Array(col.fill + 1).join("/") : col.nm
                                    }
                                    Text {
                                        id: wordText
                                        visible: !col.isBr
                                        x: 2
                                        y: neumeText.implicitHeight + 4
                                        font.family: chantRoot.lyricFont
                                        font.pixelSize: 17
                                        color: "#1a1a1a"
                                        text: (col.wd.length === 0 || /-$/.test(col.wd)) ? col.wd : col.wd + chantRoot.gapStr
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        enabled: !col.isBr && modelData.src !== undefined && modelData.src >= 0
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: chantRoot.selectSyllable(modelData.src)
                                    }
                                }
                            }
                        }
                    }
                }

                // ---------------------------------------------------- words line
                RowLayout {
                    Layout.fillWidth: true
                    Label { text: "Words"; font.bold: true }
                    Label { text: "(same \\ syllables; end with - if the word continues)"; color: softText }
                    Item { Layout.fillWidth: true }
                    Label { text: "Gap after words" }
                    SpinBox { id: wordGapBox; from: 0; to: 12; value: 3; editable: true; onValueModified: saveCfg()
                        ToolTip.visible: hovered
                        ToolTip.text: "Non-breaking spaces added after the last syllable of each word, so words do not touch (0 = none)" }
                }
                RowLayout {
                    Layout.fillWidth: true
                    ScrollView {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 56
                        clip: true
                        TextArea {
                            id: lyricsField
                            font.pixelSize: 15
                            wrapMode: TextEdit.Wrap
                            selectByMouse: true
                        color: colourBox.checked ? "transparent" : palette.text
                            selectionColor: colourBox.checked ? "#663b82f6" : palette.highlight
                            selectedTextColor: colourBox.checked ? "transparent" : palette.highlightedText
                            cursorDelegate: colourBox.checked ? caretComp : null
                            background: Rectangle {
                                color: lyricsField.palette.base
                                border.width: lyricsField.activeFocus ? 2 : 1
                                border.color: lyricsField.activeFocus ? lyricsField.palette.highlight : lyricsField.palette.mid
                                Text {
                                    visible: colourBox.checked
                                    x: lyricsField.leftPadding; y: lyricsField.topPadding
                                    width: lyricsField.width - lyricsField.leftPadding - lyricsField.rightPadding
                                    font: lyricsField.font
                                    wrapMode: Text.Wrap
                                    textFormat: Text.StyledText
                                    color: sp.windowText
                                    text: chantRoot.colourised(lyricsField.text, false)
                                }
                            }
                            placeholderText: "e.g.   Ky-\\ri-\\e\\e-\\lé-\\i-\\son"
                            onTextChanged: saveTimer.restart()
                            Keys.onPressed: function (event) {
                                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) event.accepted = true;
                            }
                        }
                    }
                    Button {
                        text: "Auto-split"
                        onClicked: autoSplitWords()
                        ToolTip.visible: hovered
                        ToolTip.text: "Turn plain text such as 'Ky-ri-e e-lé-i-son' into syllables separated by \\"
                    }
                }

                // ------------------------------------------------------- offset
                RowLayout {
                    Layout.fillWidth: true
                    visible: chantRoot.settingsOpen
                    spacing: 6
                    Label { text: "Neume offset (staff spaces, negative = up)" }
                    TextField { id: offsetField; Layout.preferredWidth: 70; text: "-0.84"; selectByMouse: true
                        onEditingFinished: saveCfg() }
                    Button { text: "▲"; focusPolicy: Qt.NoFocus; onClicked: nudge(-0.25)
                        ToolTip.visible: hovered; ToolTip.text: "Move the neumes up by 0.25 (selection, or whole score)" }
                    Button { text: "▼"; focusPolicy: Qt.NoFocus; onClicked: nudge(0.25)
                        ToolTip.visible: hovered; ToolTip.text: "Move the neumes down by 0.25 (selection, or whole score)" }
                    Button { text: "Apply offset"; onClicked: applyOffset("neume")
                        ToolTip.visible: hovered; ToolTip.text: "Set this offset on the chant in the selection, or in the whole score if nothing is selected" }
                    Item { Layout.fillWidth: true }
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: chantRoot.settingsOpen
                    spacing: 6
                    Label { text: "Words offset (staff spaces, negative = up)" }
                    TextField { id: wordOffsetField; Layout.preferredWidth: 70; text: "-0.2"; selectByMouse: true
                        onEditingFinished: saveCfg() }
                    Button { text: "▲"; focusPolicy: Qt.NoFocus; onClicked: nudgeWords(-0.1)
                        ToolTip.visible: hovered; ToolTip.text: "Move the word syllables up by 0.1 (selection, or whole score)" }
                    Button { text: "▼"; focusPolicy: Qt.NoFocus; onClicked: nudgeWords(0.1)
                        ToolTip.visible: hovered; ToolTip.text: "Move the word syllables down by 0.1 (selection, or whole score)" }
                    Button { text: "Apply offset"; onClicked: applyOffset("word")
                        ToolTip.visible: hovered; ToolTip.text: "Set this offset on the word syllables in the selection, or in the whole score if nothing is selected" }
                    Item { Layout.fillWidth: true }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Button { text: "Start neumes flush with the staff start"; onClicked: flushStart()
                        ToolTip.visible: hovered
                        ToolTip.text: "Sets the score style so the first neume sits at the left end of every staff (removes the header and bar-to-note gaps). Already in the template." }
                    Item { Layout.fillWidth: true }
                    Label { text: "Neume room %" }
                    SpinBox { id: padScaleBox; from: 0; to: 300; stepSize: 10; value: 120; editable: true; onValueModified: saveCfg()
                        ToolTip.visible: hovered
                        ToolTip.text: "Room reserved for a neume: the word syllable is padded to this percentage of the neume's width (100 = exact, 0 = no padding). Raise it if neumes crowd each other, lower it if the gaps are too big." }
                }

                ScrollView {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 78
                    TextArea {
                        id: logArea
                        readOnly: true
                        font.family: Qt.platform.os === "windows" ? "Consolas" : "monospace"
                        wrapMode: TextArea.Wrap
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Label { text: "Caeciliae chant input v" + chantRoot.version + "   \u00A9 2026 Diego Denolf   GNU GPL v3 or later"
                            color: softText; font.pixelSize: 11 }
                    Item { Layout.fillWidth: true }
                    Button { text: "Copy log"; onClicked: { logArea.selectAll(); logArea.copy(); logArea.deselect(); log("(log copied to the clipboard)"); }
                        ToolTip.visible: hovered; ToolTip.text: "Copies the whole log text to the clipboard." }
                    Button { text: "Help"; onClicked: showHelp() }
                    Button { text: "Clear"; onClicked: { codeField.text = ""; lyricsField.text = ""; titleField.text = ""; melody = []; saveCfg(); } }
                    Button { text: "Insert into score"; highlighted: true; onClicked: insertChant() }
                    Button { text: "Close"; onClicked: { saveCfg(); quit(); } }
                }
            }

            // ================================================ right: palette
            ColumnLayout {
                Layout.fillHeight: true
                Layout.preferredWidth: 520
                Layout.minimumWidth: 520
                Layout.maximumWidth: 520
                clip: true
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    // mini staff: click a row to choose a height
                    Item {
                        id: mini
                        property real cell: 13
                        Layout.preferredWidth: 96
                        Layout.preferredHeight: chantRoot.heightChars.length * cell

                        Rectangle { anchors.fill: parent; color: "#fbf8ef"; border.color: "#c9c2b0" }

                        Repeater {
                            model: chantRoot.heightChars.length
                            delegate: Item {
                                y: index * mini.cell
                                width: mini.width
                                height: mini.cell
                                property string ch: chantRoot.heightChars[index]
                                property bool isLine: "1357".indexOf(ch) >= 0

                                Rectangle {
                                    visible: isLine
                                    x: 20; width: parent.width - 24; height: 1.5
                                    y: parent.height / 2 - 0.75
                                    color: "#444"
                                }
                                Text {
                                    x: 4; anchors.verticalCenter: parent.verticalCenter
                                    text: ch; font.pixelSize: 10; color: "#777"
                                }
                                Rectangle {
                                    visible: chantRoot.h1Char === ch
                                    x: 34; anchors.verticalCenter: parent.verticalCenter
                                    width: 11; height: 11; radius: 6; color: "#3b82f6"
                                }
                                Rectangle {
                                    visible: chantRoot.h2Char === ch
                                    x: 56; anchors.verticalCenter: parent.verticalCenter
                                    width: 11; height: 11; radius: 6; color: "#f59e0b"
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: chantRoot.pickHeight(ch)
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Label { text: "Click the mini staff to choose a height:"; color: softText; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                        RadioButton {
                            text: "Height 1 (blue): " + chantRoot.h1Char
                            checked: chantRoot.pickTarget === 1
                            focusPolicy: Qt.NoFocus
                            onClicked: chantRoot.pickTarget = 1
                        }
                        RadioButton {
                            text: "Height 2 (orange): " + chantRoot.h2Char
                            checked: chantRoot.pickTarget === 2
                            focusPolicy: Qt.NoFocus
                            onClicked: chantRoot.pickTarget = 2
                        }
                        CheckBox {
                            id: markHeightBox
                            text: "marks get the orange height"
                            checked: true
                            focusPolicy: Qt.NoFocus
                            ToolTip.visible: hovered
                            ToolTip.text: "The reference writes a height before each mark (3p3. and 35P3i); it sets where the mark is drawn"
                        }
                        ComboBox {
                            Layout.fillWidth: true
                            model: chantRoot.exampleList.map(function (e) { return e.t; })
                            currentIndex: -1
                            displayText: "Insert an example..."
                            focusPolicy: Qt.NoFocus
                            onActivated: { chantRoot.insertCode(chantRoot.exampleList[index].c); currentIndex = -1; }
                        }
                    }
                }

                ScrollView {
                    id: palScroll
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentWidth: availableWidth
                    clip: true

                    Column {
                        width: palScroll.availableWidth
                        spacing: 6

                        Repeater {
                            model: chantRoot.palette
                            delegate: Column {
                                id: grpCol
                                property var grp: modelData
                                width: parent.width
                                spacing: 3

                                Label { text: grpCol.grp.title; color: softText }

                                Flow {
                                    width: parent.width
                                    spacing: 4

                                    Repeater {
                                        model: grpCol.grp.items
                                        delegate: Button {
                                            id: gb
                                            property var ent: modelData
                                            focusPolicy: Qt.NoFocus
                                            implicitHeight: 50
                                            implicitWidth: Math.max(46, glyph.implicitWidth + 16)
                                            onClicked: chantRoot.insertCode(chantRoot.codeFor(grpCol.grp.kind, ent))
                                            ToolTip.visible: hovered
                                            ToolTip.text: ent.tip
                                            contentItem: Text {
                                                id: glyph
                                                horizontalAlignment: Text.AlignHCenter
                                                verticalAlignment: Text.AlignVCenter
                                                font.family: gb.ent.txt !== undefined ? "" : chantRoot.previewFont
                                                font.pixelSize: gb.ent.txt !== undefined ? 13 : 30
                                                color: gb.ent.txt !== undefined ? sp.windowText : "#1a1a1a"
                                                text: gb.ent.txt !== undefined ? gb.ent.txt : chantRoot.sampleFor(grpCol.grp.kind, gb.ent)
                                            }
                                            background: Rectangle {
                                                radius: 3
                                                color: gb.ent.txt !== undefined
                                                       ? (gb.down ? Qt.darker(chantRoot.shadeButton, 1.15) : chantRoot.shadeButton)
                                                       : (gb.down ? "#e9e2cc" : "#fbf8ef")
                                                border.color: gb.hovered ? "#3b82f6" : "#c9c2b0"
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
