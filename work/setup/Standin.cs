// Stand-in for GitHub's release page, for testing the Update button on this PC only. Standin.exe <setup exe> <port>
using System;
using System.IO;
using System.Net;
using System.Net.Sockets;
using System.Security.Cryptography;
using System.Text;
using System.Threading;
static class Standin
{
    static void Main(string[] a)
    {
        byte[] data = File.ReadAllBytes(a[0]);
        string port = a[1];
        string hash = BitConverter.ToString(SHA256.Create().ComputeHash(data)).Replace("-", "").ToLowerInvariant();
        string wrong = (hash[0] == '0' ? "1" : "0") + hash.Substring(1);
        new Timer(delegate { Environment.Exit(0); }, null, 150000, -1);
        TcpListener l = new TcpListener(IPAddress.Loopback, int.Parse(port));
        l.Start();
        while (true)
        {
            TcpClient c = l.AcceptTcpClient();
            ThreadPool.QueueUserWorkItem(delegate
            {
                try
                {
                    using (c)
                    using (NetworkStream s = c.GetStream())
                    {
                        StreamReader r = new StreamReader(s);
                        string path = (r.ReadLine() ?? "GET /none x").Split(' ')[1];
                        while (!string.IsNullOrEmpty(r.ReadLine())) { }
                        byte[] body = data;
                        if (path != "/Earth-Streets-Setup.exe")
                        {
                            string tag = path == "/same" ? "v2028.1" : "v2028.9";
                            body = Encoding.UTF8.GetBytes("{\"tag_name\":\"" + tag + "\",\"assets\":[{\"name\":\"Earth-Streets-Setup.exe\",\"browser_download_url\":\"http://127.0.0.1:" + port + "/Earth-Streets-Setup.exe\",\"digest\":\"sha256:" + (path == "/tampered" ? wrong : hash) + "\",\"size\":" + data.Length + "}]}");
                        }
                        byte[] head = Encoding.ASCII.GetBytes("HTTP/1.1 200 OK\r\nContent-Length: " + body.Length + "\r\nConnection: close\r\n\r\n");
                        s.Write(head, 0, head.Length);
                        s.Write(body, 0, body.Length);
                    }
                }
                catch (IOException) { }
            });
        }
    }
}
