const { environment } = require('@rails/webpacker')
const sass = require('sass')

// SassのコンパイルにDart Sassを使用する
;['sass', 'moduleSass'].forEach((name) => {
  const rule = environment.loaders.get(name)

  if (!rule) return

  const sassLoader = rule.use.find(
    (loader) => loader.loader === 'sass-loader'
  )

  if (sassLoader) {
    sassLoader.options = {
      ...sassLoader.options,
      implementation: sass
    }
  }
})

module.exports = environment