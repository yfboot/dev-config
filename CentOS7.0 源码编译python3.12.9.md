1、手动编译安装openSSL 1.1.1

wget <https://www.openssl.org/source/openssl-1.1.1w.tar.gz>

tar -xzf openssl-1.1.1w\.tar.gz

cd openssl-1.1.1w

安装到 /usr/local/openssl（避免覆盖系统 OpenSSL）

./config --prefix=/usr/local/openssl --openssldir=/usr/local/openssl shared zlib

make -j2

make install

2、安装python

wget <https://www.python.org/ftp/python/3.12.9/Python-3.12.9.tgz>

tar -xzf Python-3.12.9.tgz

cd Python-3.12.9

export LDFLAGS="-L/usr/local/openssl/lib"

export CPPFLAGS="-I/usr/local/openssl/include"

export LD\_LIBRARY\_PATH="/usr/local/openssl/lib:\$LD\_LIBRARY\_PATH"

配置安装到用户目录（避免影响系统 Python）或者其他自定义目录

./configure --prefix=/app/python312 --enable-shared

编译（-j4 表示用 4 个线程，加快速度）

make -j4

安装

make install

3、设置环境变量（可选推荐）

echo 'export LD\_LIBRARY\_PATH="/usr/local/openssl/lib:/app/python312/lib:\$LD\_LIBRARY\_PATH"' >> \~/.bashrc

echo 'export PATH="/app/python312/bin:\$PATH"' >> \~/.bashrc

source \~/.bashrc

4\. 验证

python3.12 -c "import ssl; print(ssl.OPENSSL\_VERSION)"

pip install --upgrade pip

5、创建虚拟环境

python3.12 -m venv /path/to/your/env\_name

source /path/to/your/env\_name/bin/activate
