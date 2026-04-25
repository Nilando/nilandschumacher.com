#!/home/lando/.cargo/bin/nilang

print("");

fs = import("/home/lando/.nilang/plugins/libfs.so");

fn parse_md_file(file_data) {
  result = {};

  split_data = file_data
    .split('---')
    .filter(fn (val) { val != ""; });

  raw_headers = split_data.first().trim().split('\n');
  raw_contents = split_data.last().trim();

  for raw_header in raw_headers {
    key_val = raw_header.split(":");

    result[sym(key_val.first().trim())] = key_val.last().trim();
  }

  result.raw_contents = raw_contents;

  return result;
}

fn create_html_body(raw_contents) {
  raw_contents
    .split("\n\n")
    .filter(fn(p) { line != ""; })
    .map(fn (p) { 
      if p.starts_with('IMAGE') {
        image_data = p.split('|');

        return "<img src='/images/{image_data[1]}' alt='{image_data[2]}' loading='lazy'>"; 
      }
      if p.starts_with('#### ') {
        return "<h4>{p.slice(5, #p)}</h4>"; 
      }

      if p.starts_with('### ') {
        return "<h3>{p.slice(4, #p)}</h3>"; 
      }

      if p.starts_with('## ') {
        return "<h2>{p.slice(3, #p)}</h2>"; 
      }

      if p.starts_with('# ') {
        return "<h1>{p.slice(2, #p)}</h1>"; 
      }

      "<p>{p}</p>"; 
      })
    .join("\n");
}

fn date_to_days(date_str) {
  split = date_str.split('-').map(fn(s) { int(s); });

  (split[0] * 365) + (split[1] * 30) + (split[2]);
}

fn default_header() {
  "<head>
    <link rel='stylesheet' href='/css/styles.css'>
  </head>";
}

fn wrap_body_with_layout(parsed_md_file, body_html, layout) {
  "<!DOCTYPE html>
  <html>
  {default_header()}
  <body>
  <h4><a href='/index.html'>Home</a></h4>
  <h1>{parsed_md_file.title}</h1>
  <p>{parsed_md_file.date}</p>
  <p>Topics: {parsed_md_file.categories.split(' ').join(', ')}</p>
  {body_html}
  </body>
  </html>";
}

fn compile_file_to_html(parsed_md_file) {
  // 1. convert contents into html body
  html_body = create_html_body(parsed_md_file.raw_contents);

  // 2. apply the selected layout
  complete_html = wrap_body_with_layout(parsed_md_file, html_body, parsed_md_file.layout);

  complete_html;
}

fn write_html_file(path, html) {
  file_path = "_site/{path}.html";
  print("Writing: {file_path}");
  fs["write_file"](file_path, html);
}

fn load_posts() {
  post_file_paths = fs["read_dir"]("posts");
  result = [];

  for path in post_file_paths {
    parsed_md_file = parse_md_file(fs["read_file"](path));
    
    parsed_md_file.path = path.split('.').first();
    parsed_md_file.date_as_days = date_to_days(parsed_md_file.date);

    if parsed_md_file.draft || parsed_md_file.archive { continue; }

    result << parsed_md_file;
  }

  result.sort(fn(a, b) { a.date_as_days < b.date_as_days; });
}


fn create_index_page(posts) {
  body_html = posts.map(fn(post) {"<li>{post.date} | <a href='{post.path}.html'>{post.title}</a></li>"; }).join('\n');
  html = "<!DOCTYPE html>
  <html>
  {default_header()}
  <body>
  <h1>All Posts</h1>
  <ul>
  {body_html}
  </ul>

  </body>
  </html>";

  write_html_file("index", html);
}

fn write_posts(posts) {
  for post in posts {
    html = compile_file_to_html(post);

    write_html_file(post.path, html);
  }
}

fn copy_images() {
  print("Copying Images ...");

  post_file_paths = fs["read_dir"]("./images");
  for path in post_file_paths {
    origin = "{path}";
    dest = "./_site/{path}";

    print("Copying: {path}");

    fs["copy"](origin, dest);
  }
}

fn copy_styles() {
  print("Copying Styles ...");

  post_file_paths = fs["read_dir"]("./css");
  for path in post_file_paths {
    origin = "{path}";
    dest = "./_site/{path}";

    print("Copying: {path}");

    fs["copy"](origin, dest);
  }
}

fn write_pages(posts) {
  print("Writing pages ...");

  create_index_page(posts);
}

fn reset_site_folder() {
  print("Clearing ./_site folder ...");
  paths = fs["read_dir"](".");

  if paths.find("./_site") {
    directories_to_clear = ["./_site/images", "./_site/posts", "./_site/css", "./_site/js", "./_site"];

    for dir in directories_to_clear {
      for path in fs["read_dir"](dir) {
        fs["remove_file"](path);
      }

      fs["remove_dir"](dir);
    }
  }

  fs["create_dir"]("./_site");
  fs["create_dir"]("./_site/posts");
  fs["create_dir"]("./_site/images");
  fs["create_dir"]("./_site/css");
  fs["create_dir"]("./_site/js");
}


reset_site_folder();
posts = load_posts();
write_pages(posts);
write_posts(posts);
copy_images();
copy_styles();
