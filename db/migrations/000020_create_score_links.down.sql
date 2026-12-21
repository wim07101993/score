-- Going back closes every link: the ones that had time left stop working along
-- with the ones that were over. The scores they opened are left as they are,
-- and whoever was handed a link is back to what the version without links gave
-- them, which is nothing.
DROP TABLE IF EXISTS score_links;
