/**
 * middleware/upload.middleware.js
 * Buffers incoming files in memory so they can be encrypted before ever
 * touching disk or cloud storage. 50 MB cap per file (tune as needed).
 *
 * Every file's mimetype is normalised on the way in: a client that posts
 * a bare Blob (the local agent, scripts) gets application/octet-stream
 * from multer, which would skip OCR and break the preview — so a generic
 * type is replaced with the one implied by the file's extension (see
 * utils/mimeType.js). Every route using this middleware benefits.
 */
const multer = require('multer');
const { resolveMimeType } = require('../utils/mimeType');

const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 50 * 1024 * 1024 },
  fileFilter: (req, file, cb) => {
    // eslint-disable-next-line no-param-reassign
    file.mimetype = resolveMimeType(file.originalname, file.mimetype);
    cb(null, true);
  },
});

module.exports = upload;
