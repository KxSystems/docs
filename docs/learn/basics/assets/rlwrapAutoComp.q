/
 rlwrapAutoComp.q: write the names defined in a q session to a file, for tab completion with rlwrap.

   rlwrap -f ~/qRlwrapAutoComplete.txt q

 Adapted from rlwrapAutoComp.q by E M Cunning, Kx Systems, 2020.01.29
   https://github.com/emc211/wp/blob/master/rlwrap/rlwrapAutoComp.q
 which is licensed under the Apache License 2.0 (https://www.apache.org/licenses/LICENSE-2.0).
 Changes from the original:
   - Only namespaces are walked. The original also walked dictionary variables,
     and listed their keys as names (.app.cfg.host).
   - The names are the ones to type in a new session, which starts in the root namespace: the variables in
     the root and in .q without a prefix, all others with their full name. The original used the namespace
     that was current when it wrote the file, and wrote ..name for the root variables when that was not the root.
   - Every namespace is listed once, with a trailing dot (.app.). The original also listed .app.
   - The reserved words in .Q.res (avg, select, sum, ...) are included.
   - .rac.writeRlwrapFile takes no file name and writes to ~/qRlwrapAutoComplete.txt
     when called with ::.

 Usage:
   \l rlwrapAutoComp.q
   \l mylib.q                                     / load your code first, so its names are included
   .rac.writeRlwrapFile[]                         / all namespaces, to ~/qRlwrapAutoComplete.txt
   .rac.writeRlwrapFile `:/tmp/words.txt          / all namespaces, to another file
   .rac.writeRlwrapFileSubset[`.app`.util; `:/tmp/words.txt]   / only these namespaces
   .rac.buildList `.app`.util                     / the names, to check them before writing
   .rac.buildList[]                               / all names
\

\d .rac

// @kind data
// @desc Namespaces to leave out, as full names. Add to it to leave out more.
ign:enlist`.rac

// @private
// @desc Whether a full name refers to a namespace. A namespace is a dictionary whose first key is the null symbol,
// which tells it apart from a dictionary variable.
// @param n {symbol} Full name, for example `.app`
// @return {boolean}
isNs:{[n:`s] $[99h=type v:@[get;n;::];`~first key v;0b]}

// @private
// @desc The full name of the entry c of namespace ns
// @param ns {symbol} Namespace, for example `.app` or `.` for the root
// @param c {symbol} Entry
// @return {symbol}
full:{[ns:`s;c:`s] `$$[ns=`.;".",string c;string[ns],".",string c]}

// @private
// @desc The full names of the variables and namespaces in a namespace. The root also holds the other namespaces.
// @param ns {symbol} Namespace
// @return {symbol[]}
entries:{[ns:`s] full[ns] each (key[ns],$[ns=`.;key`;`$()]) except`}

// @private
// @desc The full names of everything in the namespaces ns and below them, leaving out the namespaces in ign
// @param ns {symbol} Namespace
// @return {symbol[]}
walk:{[ns:`s]
  e:entries[ns] except ign;
  e,raze walk each e where isNs each e}

// @private
// @desc A full name as typed in a new session. A variable in the root or in .q is typed without its namespace.
// A namespace keeps its full name and gets a trailing dot, to complete the names in it.
// @param f {symbol} Full name
// @return {string}
show1:{[f:`s]
  parts:"."vs string f;
  par:`$$[1<count p:"."sv -1_parts;p;"."];
  $[isNs f;string[f],".";par in`.q`.;last parts;string f]}

// @desc The names in the namespaces ns, and below them, as completions. For all namespaces it adds the reserved words of q.
// @param ns {symbol[]|(::)|symbol} Namespaces, for example `.app`.util`. :: or the null symbol means all of them.
// @return {string[]} Sorted and distinct names
buildList:{[ns]
  every:1b~null ns;
  ns:$[every;enlist`.;(),ns];
  top:$[every;`$();ns where isNs each ns];
  res:$[every;string each .Q.res;()];
  asc distinct res,show1 each distinct top,raze walk each ns}

// @desc Write the names in the namespaces ns to a file, for rlwrap -f
// @param ns {symbol[]|(::)} Namespaces. :: or the null symbol means all of them.
// @param f {hsym|(::)} File to write. :: means ~/qRlwrapAutoComplete.txt
// @return {hsym} The file
writeRlwrapFileSubset:{[ns;f]
  f:$[(::)~f;hsym`$getenv[`HOME],"/qRlwrapAutoComplete.txt";f];
  f 0: buildList ns}

// @desc Write the names in all namespaces to a file, for rlwrap -f
// @param f {hsym|(::)} File to write. :: means ~/qRlwrapAutoComplete.txt
// @return {hsym} The file
writeRlwrapFile:writeRlwrapFileSubset[`]

\d .
