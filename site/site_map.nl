fs = import("/home/lando/.nilang/plugins/libfs.so");

fn date_to_days(date_str) {
  split = date_str.split('-').map(fn(s) { int(s); });

  (split[0] * 365) + (split[1] * 30) + (split[2]);
}

fn file_name(path) {
  path.split("/").last();
}

fn strip_ext(name) {
  parts = name.split(".");

  ^parts;

  parts.join("");
}

// Splits a raw post file into { meta, body }.
fn parse_frontmatter(raw) {
  frontmatter_match = $regex_match(raw, "---\n(.*\n)*---\n", 999).first();

  if frontmatter_match == null || frontmatter_match.start != 0 {
    return { meta: null, body: raw };
  }

  raw_frontmatter = raw.slice(frontmatter_match.start, frontmatter_match.end);

  meta = {};
  for line in raw_frontmatter.split('\n') {
    if #line == 0 || line == "---" {
      continue;
    } else {
      split_line = line.split(':');
      key = split_line.first().trim();
      value = split_line.last().trim();

      meta[sym(key)] = value;
    }
  }

  body = raw.slice(frontmatter_match.end, #raw);

  { meta: meta, body: body };
}

// Collects the slugs a post links to: [[slug]] or [[slug]]
fn extract_post_refs(body) {
  matches = $regex_match(body, "\\[\\[.*\\]\\]", 999);

  if matches == null {
    return [];
  }

  refs = [];

  for match in matches {
    refs << body.slice(match.start + 2, match.end - 2);
  }

  refs;
}

// Collects the image files a post embeds: ![alt text](file.webp)
fn extract_image_refs(body) {
  matches = $regex_match(body, "\\!\\[.*\\]\\(.*\\)", 999);

  if matches == null {
    return [];
  }

  refs = [];

  for match in matches {
    ref_slice = body.slice(match.start + 1, match.end);
    if $regex_match(ref_slice, "\\[.*\\]", 1) == null {
      print("ERROR: failed to parse image ref!");
      print("This may be due how regex match handles unicode");
      print("Temp Fix: remove special unicode chars from post ");
      print("TODO: Fix Regex Interaction with unicode");
    }
    alt_text_match = $regex_match(ref_slice, "\\[.*\\]", 1).first();
    file_name_match = $regex_match(ref_slice, "\\(.*\\)", 1).first();

    file_name = ref_slice.slice(file_name_match.start + 1, file_name_match.end - 1);
    alt_text = ref_slice.slice(alt_text_match.start + 1, alt_text_match.end - 1);

    refs << { file_name: file_name, alt_text: alt_text };
  }

  refs;
}

// read_dir errors on a missing directory, so check the cwd listing first
fn read_dir_or_empty(dir) {
  if fs["read_dir"](".").find(fn(path) { path == "./{dir}"; }) == null {
    return [];
  }

  fs["read_dir"](dir);
}

fn load_post(path) {
  print("Loading Post: {path}");
  parsed = parse_frontmatter(fs["read_file"](path));

  {
    int_date: date_to_days(parsed.meta.date),
    slug: strip_ext(file_name(path)),
    path: path,
    meta: parsed.meta,
    raw_body: parsed.body,
    post_refs: extract_post_refs(parsed.body),
    image_refs: extract_image_refs(parsed.body),
    generate_body: fn(self) {
      print("Generating Post Body: {self.meta.title} ...");

      body = self.raw_body;

      // convert md headers to html headers
      // find all image refs and replace with image tags
      header_matches = $regex_match(body, "\\S#+.*\n", 999) || [];
      header_replacements = [];
      for match in header_matches { 
        slice = body.slice(match.start, match.end);
        parts = slice.split(' ');
        header_number = #parts[0];
        header_contents = parts.slice(1, #parts).join(' ').trim();
        header_replacements << "<h{header_number}>{header_contents}</h{header_number}>\n";
      }

      for replacement in header_replacements {
        body = $regex_sub(body, "#+.*\n", replacement);
      }

      // find all image refs and replace with image tags
      for image_ref in self.image_refs {
        image_tag = "<img src='/images/{image_ref.file_name}' alt='{image_ref.alt_text}' loading='lazy'>";

        body = $regex_sub(body, "!\\[.*\\]\\(.*\\)", image_tag);
      }

      // find all post refs and replace with anchor tags

      // wrap everything in p tags
      self.body = body
        .split('\n\n')
        .filter(fn(item) { item != null && item.trim() != ''; })
        .map(fn(item) { 
            if item.trim()[0] == '<' {
              item;
            } else {
              "<p>{item}</p>"; 
            }
          })
        .join("\n");
    }
  };
}

site_map = {
  init: fn(self) {
    print("Initializing site map...");

    self.layouts = [];
    self.posts = [];
    self.pages = [];
    self.images = [];
    self.css = [];
    self.js = [];
  },

  build: fn(self) {
    print("Building site map...");

    print("Reading Layouts...");
    for path in read_dir_or_empty("layouts") {
      self.layouts << { name: strip_ext(file_name(path)), contents: fs["read_file"](path) };
    }

    print("Reading Posts...");
    for path in read_dir_or_empty("posts") {
      self.posts << load_post(path);
    }

    print("Sorting Posts ...");
    self.posts = self.posts
        .filter(fn(post) { !(post.meta.archive || post.meta.draft); })
        .sort(fn(a, b) { a.int_date < b.int_date; });

    print("Reading Pages...");
    self.pages = read_dir_or_empty("pages");

    print("Reading Images...");
    for path in read_dir_or_empty("images") {
      self.images << { name: file_name(path), path: path };
    }

    print("Reading Css...");
    self.css = read_dir_or_empty("css");

    print("Reading Js...");
    self.js = read_dir_or_empty("js");

    print("Site Map Built!");
  },

  print_summary: fn(self) {
    print("site map: {#self.posts} posts, {#self.images} images, {#self.pages} pages, {#self.layouts} layouts, {#self.css} css, {#self.js} js");

    for post in self.posts {
      print("");
      print("  {post.slug}");
      print("    meta:       {post.meta}");
      print("    post_refs:  {post.post_refs}");
      print("    image_refs: {post.image_refs}");
    }
  },

  validate: fn(self) {
    print("Validating site map ...");

    print("Validation Skipped! Not yet implemented");

    // collect all image refs
    // collect all post refs

    // ensure images == image_refs
    // ensure posts == post refs
  },

  generate_posts: fn(self) {
    print("Generating HTML files ...");

    for post in self.posts {
      layout_name = post.meta.layout;
      layout = self.layouts.find(fn(layout) { layout.name == layout_name; });

      post.generate_body();

      post.html = $regex_sub(layout.contents, '\\{\\{CONTENTS\\}\\}', post.body);
      post.html = $regex_sub(post.html, '\\{\\{TITLE\\}\\}', post.meta.title);
      post.html = $regex_sub(post.html, '\\{\\{DATE\\}\\}', post.meta.date);
      post.html = $regex_sub(post.html, '\\{\\{CATEGORIES\\}\\}', post.meta.categories);
    }
  },

  create_page_files: fn(self) {
    for path in self.pages {
      page = fs["read_file"](path);
      if path == "pages/index.html" {
        all_posts = "";

        for post in self.posts {
          link = "<li>{post.meta.date} | <a href='posts/{post.slug}.html'>{post.meta.title}</a></li>";

          all_posts << link;
        }


        index_html = $regex_sub(page, '\\{\\{ALL_POSTS\\}\\}', all_posts);

        fs["write_file"]("_site/index.html", index_html);
        continue;
      }

      if path == "pages/404.html" {
        fs["write_file"]("_site/404.html", page);
      }
    }
  },

  build_public_directory: fn(self) {
    self.reset_site_folder();

    print("Building public directory ...");

    print("Copying images ...");
    self.copy_directory_to_public("images");

    print("Copying CSS ...");
    self.copy_directory_to_public("css");

    print("Copying JS ...");
    self.copy_directory_to_public("js");

    print("Copying posts ...");
    self.create_post_files();

    print("Copying pages ...");
    self.create_page_files();
  },

  create_post_files: fn(self) {
    for post in self.posts {
      file_path = "_site/posts/{post.slug}.html";

      print("Writing: {file_path}");

      fs["write_file"](file_path, post.html);
    }
  },

  reset_site_folder: fn(self) {
    print("Reseting public directory ...");

    directories_to_clear = ["_site/pages", "_site/images", "_site/posts", "_site/css", "_site/js"];

    if fs["read_dir"](".").find(fn(path) { path == "./_site"; }) == null {
      fs["create_dir"]("./_site");
    }

    paths = fs["read_dir"]("./_site");
    for dir in directories_to_clear {
      if paths.find(fn(path) { path == "./{dir}"; }) != null {
        for path in fs["read_dir"](dir) {
          fs["remove_file"](path);
        }
      } else {

        fs["create_dir"](dir);
      }
    }
  },

  copy_directory_to_public: fn(self, directory) {
    for path in read_dir_or_empty(directory) {
      dest = "./_site/{path}";

      print("Copying: {path}");

      fs["copy"]("{path}", dest);
    }
  }
};

return site_map;
