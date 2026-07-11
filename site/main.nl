#!nilang

site_map = import("./site_map.nl");

site_map.init();
site_map.build();
site_map.print_summary();
site_map.validate();
site_map.generate_posts();
site_map.build_public_directory();

print("Done!");
