resource "aws_s3_bucket" "web_bucket" {
  bucket_prefix = "web-bucket"
  force_destroy = true
}

resource "aws_s3_bucket_public_access_block" "web_bucket" {
  bucket = aws_s3_bucket.web_bucket.id

  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

resource "null_resource" "upload_landing_page" {
  provisioner "local-exec" {
    command = <<EOT
      aws s3 sync pages/landing/ s3://${aws_s3_bucket.web_bucket.bucket}/landing --delete
    EOT
  }

  triggers = {
    hash = filesha256("pages/landing/index.html")
  }
}

resource "null_resource" "upload_error_page" {
  provisioner "local-exec" {
    command = <<EOT
      aws s3 sync pages/error/ s3://${aws_s3_bucket.web_bucket.bucket}/error --delete
    EOT
  }

  triggers = {
    hash = filesha256("pages/error/index.html")
  }
}

resource "aws_s3_bucket_website_configuration" "web_bucket_config" {
  bucket = aws_s3_bucket.web_bucket.id

  index_document {
    suffix = "index.html"
  }

  error_document {
    key = "index.html"
  }
}

data "aws_iam_policy_document" "public_read" {
  statement {
    sid       = "PublicReadGetObject"
    effect    = "Allow"
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.web_bucket.arn}/*"]

    principals {
      type        = "AWS"
      identifiers = ["*"]
    }
  }
}

resource "aws_s3_bucket_policy" "web_bucket_policy" {
  bucket = aws_s3_bucket.web_bucket.id
  policy = data.aws_iam_policy_document.public_read.json
}

