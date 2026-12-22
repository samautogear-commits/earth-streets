# Same check for the finished games. The engine's own text (paths from its build machines) is expected.
param([string]$Path)
Add-Type -TypeDefinition @'
using System;using System.IO;using System.Text;using System.Text.RegularExpressions;using System.Collections.Generic;
public static class ExeScan{public static string Run(string p){var b=File.ReadAllBytes(p);var r=new Regex(@"(gh[po]_[A-Za-z0-9]{30}|github_pat_\w{20}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{30}|[A-Za-z0-9._%+-]+@(gmail|yahoo|outlook|hotmail|icloud)\.com|[A-Z]:[\\/]{1,2}Users[\\/]{1,2}[A-Za-z0-9._ -]{2,20}|AppData[\\/]Roaming)",RegexOptions.IgnoreCase|RegexOptions.Compiled);var d=new SortedDictionary<string,int>();int step=8<<20;for(int o=0;o<b.Length;o+=step){int n=Math.Min(step+200,b.Length-o);foreach(Match m in r.Matches(Encoding.GetEncoding(28591).GetString(b,o,n))){int c;d.TryGetValue(m.Value,out c);d[m.Value]=c+1;}}var s=new StringBuilder(Path.GetFileName(p)+": ");if(d.Count==0)s.Append("nothing private");foreach(var k in d)s.Append(k.Value+"x "+k.Key+"; ");return s.ToString();}}
'@
[ExeScan]::Run($Path)
